import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/model/book_pages.dart';
import 'package:komga_reader/common/model/epub_manifest.dart';
import 'package:komga_reader/common/platform_value.dart';
import 'package:komga_reader/read/models/epub_reader_index.dart';
import 'package:komga_reader/read/models/reading_progress.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';
import 'package:uuid/uuid.dart';

class LocalReading {
  static final _changes = StreamController<void>.broadcast();
  static Stream<void> get changes => _changes.stream;
  static final _db = sqlite3.open(p.join(appDataDirectory.path, 'local_reading.db'))
    ..execute('''
      CREATE TABLE IF NOT EXISTS recent (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        path TEXT NOT NULL UNIQUE ${Platform.isWindows ? 'COLLATE NOCASE' : ''},
        filename TEXT NOT NULL, title TEXT NOT NULL, media_type TEXT NOT NULL,
        bookmark BLOB, fingerprint TEXT NOT NULL,
        position TEXT NOT NULL, chapter TEXT, resource TEXT NOT NULL,
        progress REAL NOT NULL, last_read INTEGER NOT NULL
      );
      CREATE INDEX IF NOT EXISTS by_content ON recent(fingerprint);
      CREATE INDEX IF NOT EXISTS by_time ON recent(last_read DESC, id DESC);
    ''');

  static ResultSet recent(String query, String? type, int limit) => _db.select(
    '''
    SELECT id, path, filename, title, media_type, chapter, progress, last_read FROM recent
    WHERE (? IS NULL OR media_type = ?)
      AND (instr(lower(title), lower(?)) OR instr(lower(filename), lower(?)))
    ORDER BY last_read DESC, id DESC LIMIT ?
  ''',
    [type, type, query, query, limit],
  );

  static void remove(int id) {
    _db.execute('DELETE FROM recent WHERE id = ?', [id]);
    _changes.add(null);
  }

  static void clear() {
    _db.execute('DELETE FROM recent');
    _changes.add(null);
  }

  static Uint8List? bookmark(String path) => _db.select('SELECT bookmark FROM recent WHERE path = ?', [path]).firstOrNull?['bookmark'];

  static bool removeMissing(String path) {
    _db.execute('DELETE FROM recent WHERE path = ?', [path]);
    if (_db.updatedRows == 0) return false;
    _changes.add(null);
    return true;
  }

  Uint8List? accessBookmark;
  final String path;
  final String title;
  final String type;
  final String fingerprint;
  final Row? _previous;
  late final _index = _previous == null
      ? const EpubReaderIndex(chapter: 0, page: 0, totalPage: 0)
      : EpubReaderIndex.fromStored(_previous['position']);
  int? _id;
  String? _saved;

  LocalReading._(this.path, this.title, this.type, this.fingerprint, this._previous);

  static LocalReading? lookup(String path, String title, String type, Iterable<ArchiveFile> files) {
    if (!GlobalConstant.instance.rememberLocalProgress) return null;
    final samePath = _db.select('SELECT * FROM recent WHERE path = ?', [path]).firstOrNull;
    // 同路径修订沿用进度，后续改名按最新内容匹配。只读取 ZIP 条目元数据。
    final fingerprint = const Uuid().v5(Namespace.url.value, '$type/${files.map((f) => '${f.crc32}:${f.size}').join('/')}');
    final previous =
        samePath ??
        _db.select('SELECT * FROM recent WHERE fingerprint = ? ORDER BY last_read DESC, id DESC LIMIT 1', [fingerprint]).firstOrNull;
    return LocalReading._(path, title, type, fingerprint, previous);
  }

  EpubReaderIndex epubIndex(EpubManifest manifest) {
    final chapter =
        manifest.chapterForBookmark(_index.chapter, null, _previous?['resource']) ??
        manifest.chapterForBookmark(_index.chapter, _previous?['chapter'], null) ??
        _index.chapter.clamp(0, manifest.readingOrder.length - 1);
    return EpubReaderIndex(
      chapter: chapter,
      page: _index.page,
      totalPage: _index.totalPage,
      textOffset: _index.textOffset,
      webOffset: _index.webOffset,
    );
  }

  double? get mangaOffset => _index.scrollFraction;

  int mangaPage(List<BookPageInfo> pages) {
    if (_previous == null) return 0;
    final page = pages.indexWhere((page) => page.fileName == _previous['resource']);
    return page < 0 ? _index.chapter.clamp(0, pages.length - 1) : page;
  }

  void save(String position, String? chapter, String resource, double progress) {
    if (_saved == position || !GlobalConstant.instance.rememberLocalProgress) return;
    final values = [position, chapter, resource, progress, DateTime.now().millisecondsSinceEpoch];
    if (_id == null) {
      _id = _previous?['id'];
      final data = [accessBookmark, path, p.basename(path), title, type, fingerprint, ...values];
      if (_id == null) {
        _db.execute('''INSERT INTO recent (bookmark, path, filename, title, media_type, fingerprint,
          position, chapter, resource, progress, last_read) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)''', data);
        _id = _db.lastInsertRowId;
      } else {
        _db.execute(
          '''UPDATE recent SET bookmark=?, path=?, filename=?, title=?, media_type=?, fingerprint=?,
          position=?, chapter=?, resource=?, progress=?, last_read=? WHERE id=?''',
          [...data, _id],
        );
      }
    } else {
      _db.execute('UPDATE recent SET position=?, chapter=?, resource=?, progress=?, last_read=? WHERE id=?', [...values, _id]);
    }
    _saved = position;
    _changes.add(null);
  }
}
