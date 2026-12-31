import 'dart:convert';
import 'dart:isolate';

import 'package:adaptive_theme/adaptive_theme.dart';
import 'package:archive/archive.dart';
import 'package:collection/collection.dart';
import 'package:drift/drift.dart';
import 'package:komga_reader/common/db/drift_db.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/helper/event_util.dart';

class ReadingBackup {
  static const _version = 3;

  final DateTime exportedAt;
  final List<ReadBookmark> bookmarks;
  final List<ReadRecord> records;
  final List<BookInfo> books;
  final Map<String, dynamic> settings;
  final AdaptiveThemeMode theme;

  ReadingBackup._(this.exportedAt, this.bookmarks, this.records, this.books, this.settings, this.theme);

  bool get isLarge => books.length + bookmarks.length + records.length >= 8000;

  static Future<ReadingBackup> collect(AdaptiveThemeMode theme) {
    final db = DriftDB.instance;
    final owner = db.owner;
    return db.transaction(() async {
      final bookmarks = await (db.select(db.readBookmarks)
            ..where((t) => t.owner.equals(owner))
            ..orderBy([(t) => OrderingTerm.asc(t.id)]))
          .get();
      // 同秒结束时按行号判断最后一次阅读，恢复时需按原写入顺序分配新行号。
      final records = await (db.select(db.readRecords)
            ..where((t) => t.owner.equals(owner))
            ..orderBy([(t) => OrderingTerm.asc(t.id)]))
          .get();
      final books = await db.bookInfoDao.forOwner(owner);
      return ReadingBackup._(
        DateTime.now(),
        bookmarks,
        records,
        books,
        GlobalConstant.instance.exportReadingSettings(),
        theme,
      );
    });
  }

  Future<Uint8List> encode() => Isolate.run(() {
    final zip = Archive();
    void add(String name, Object value) => zip.addFile(ArchiveFile.string('$name.json', jsonEncode(value)));
    List<Map<String, dynamic>> rows(List<DataClass> entries) => [
      for (final entry in entries)
        entry.toJson()
          ..remove('id')
          ..remove('syncState')
          ..remove('owner'),
    ];

    add('manifest', {'version': _version, 'exportedAt': exportedAt.toUtc().toIso8601String()});
    add('bookmarks', rows(bookmarks));
    add('records', rows(records));
    add('books', rows(books));
    add('settings', {...settings, 'theme': theme.name});
    return ZipEncoder().encodeBytes(zip);
  });

  static ReadingBackup decode(Uint8List bytes) {
    final zip = ZipDecoder().decodeBytes(bytes, verify: true);
    dynamic read(String name) => jsonDecode(utf8.decode(zip.findFile('$name.json')!.content));
    final manifest = read('manifest');
    if (manifest['version'] != _version) throw const FormatException('不支持的备份版本');

    // 本机行号、账号和同步状态不跨设备传递。
    List<T> rows<T>(String name, T Function(Map<String, dynamic>) parse) => [
      for (final row in read(name) as List)
        parse({...row as Map<String, dynamic>, 'id': 0, 'syncState': -1, 'owner': ''}),
    ];

    final settings = read('settings') as Map<String, dynamic>;
    return ReadingBackup._(
      DateTime.parse(manifest['exportedAt']).toLocal(),
      rows('bookmarks', ReadBookmark.fromJson),
      rows('records', ReadRecord.fromJson),
      rows('books', BookInfo.fromJson),
      settings,
      AdaptiveThemeMode.values.asNameMap()[settings['theme']] ?? AdaptiveThemeMode.light,
    );
  }

  Future<void> restore() async {
    final db = DriftDB.instance;
    final owner = Value(db.owner);
    await db.transaction(() async {
      await db.batch((batch) {
        for (final book in books) {
          batch.insert(
            db.bookInfos,
            book.toCompanion(false).copyWith(id: const Value.absent()),
            mode: InsertMode.insertOrIgnore,
          );
        }
        for (final mark in bookmarks) {
          final row = mark.toCompanion(false).copyWith(
            id: const Value.absent(),
            owner: owner,
            syncState: const Value(-1),
          );
          batch.insert(db.readBookmarks, row, mode: InsertMode.insertOrIgnore);
        }
      });
      // 同一事务内分批写入，给加载动画留出绘制帧的机会。
      for (final rows in records.slices(500)) {
        await Future<void>.delayed(Duration.zero);
        await db.batch((batch) {
          for (final record in rows) {
            final row = record.toCompanion(false).copyWith(id: const Value.absent(), owner: owner);
            batch.insert(db.readRecords, row, mode: InsertMode.insertOrIgnore);
          }
        });
      }
      await GlobalConstant.instance.restoreReadingSettings(settings);
    });
    EventUtil.fire(const UpdateReadRecordEvent());
    EventUtil.fire(const NovelReadConfigChangedEvent());
  }
}
