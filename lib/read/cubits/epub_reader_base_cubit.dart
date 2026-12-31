import 'package:komga_reader/common/db/local_reading.dart';
import 'package:komga_reader/common/helper/book_agent.dart';
import 'package:komga_reader/common/ui/reader_window.dart';
import 'package:komga_reader/common/model/book.dart' show Book;

import 'dart:convert';

import 'package:archive/archive.dart' show Archive;

import 'package:komga_reader/common/bloc/base_state.dart';
import 'package:komga_reader/common/db/drift_db.dart';
import 'package:komga_reader/common/db/read_bookmark_dao.dart';
import 'package:komga_reader/read/helper/reading_session.dart';
import 'package:komga_reader/common/model/epub_manifest.dart';
import 'package:komga_reader/read/models/epub_reader_index.dart';
import 'package:komga_reader/read/models/epub_search.dart';
import 'package:komga_reader/read/models/epub_progress.dart';
import 'package:komga_reader/read/utils/epub_html_extractor.dart';
import 'package:komga_reader/common/model/book_progression.dart';
import 'package:collection/collection.dart';

import 'dart:async';

enum AlbumFilter { all, body, glossary, before }

enum EpubMove { jump, back, forward, turn }

typedef EpubHistory = ({EpubReaderIndex? back, EpubReaderIndex? forward, bool quick});

class InitialPositionMissing extends BaseState {}

/// EPUB 阅读器参数
class EpubReaderExtra {
  final Book? book;
  final LocalReading? local;
  final Archive? localArchive;
  final String epubPath;
  final EpubIndex? index;
  final EpubProgress progress;
  final EpubReaderIndex initialIndex;
  final String initialAnchor;
  final ReadBookmark? initialBookmark;
  final bool fromHistory;
  final bool incognito;

  EpubReaderExtra({
    required this.book,
    this.local,
    this.localArchive,
    required this.epubPath,
    this.index,
    required this.progress,
    required this.initialIndex,
    this.initialAnchor = '',
    this.initialBookmark,
    this.fromHistory = false,
    this.incognito = false,
  });
}

/// @author wuhb
/// @createdOn 2025/11/29
/// 电子书阅读器基础 Cubit
abstract class EpubReaderBaseCubit extends CommonCubit with ReadingSession {
  final EpubReaderExtra extra;
  EpubManifest get manifest => extra.progress.manifest;
  @override
  LocalReading? get local => extra.local;
  @override
  String get localResource => manifest.readingOrder[curIndex.chapter].getHrefWithoutResource();
  bool get temporary => extra.book == null;
  String get bookId => book!.id;
  @override
  Book? get book => extra.book;
  @override
  bool get incognito => temporary || extra.incognito;
  EpubReaderIndex curIndex;
  int _pageTurns = 0;
  int get pageTurns => _pageTurns;

  @override
  void didTurnPage() {
    super.didTurnPage();
    _pageTurns++;
  }

  final _back = <EpubReaderIndex>[];
  final _forward = <EpubReaderIndex>[];
  bool _hideReturn = false;

  EpubHistory get history => (back: _back.lastOrNull, forward: _forward.lastOrNull, quick: _back.isNotEmpty && !_hideReturn);

  // 仅在定位成功、替换 curIndex 前提交。回退时保存刚刚读到的页。
  void commitMove(EpubMove move, EpubReaderIndex target) {
    switch (move) {
      case EpubMove.turn:
        return;
      case EpubMove.jump:
        if (target.chapter == curIndex.chapter && target.page == curIndex.page) return;
        _back.add(curIndex);
        _forward.clear();
        _hideReturn = false;
      case EpubMove.back:
        _back.removeLast();
        _forward.add(curIndex);
      case EpubMove.forward:
        _forward.removeLast();
        _back.add(curIndex);
    }
  }

  void dismissReturn() {
    _hideReturn = true;
    updateState();
  }

  // 临时书仅在首次搜索或打开随书面板时构建，随阅读会话清理。
  late final Future<EpubIndex> _index = _openIndex();
  Future<EpubIndex> _openIndex() async {
    if (extra.index case final saved?) return saved;
    final dir = extractor.temporaryDirectory;
    // 索引在首次搜索或查看随书资料时重新打开原文件，需单独申请沙盒访问权限。
    final data = await BookAgent.withLocalAccess(extra.epubPath, (_) => EpubIndex.build(extra.epubPath, manifest, dir));
    return EpubIndex(dir.path, data);
  }

  AlbumFilter albumFilter = AlbumFilter.before;
  late Future<Set<String>> Function() previousImages;
  late Future<Map<String, dynamic>?> Function() screenStart;
  late final search = EpubSearch(_index, screenStart);
  late void Function(String query, Map<String, dynamic>? start) searchSelection;
  EpubHtmlExtractor get extractor;
  late final glossary = extra.index?.glossary(extractor) ?? EpubGlossary(extractor, manifest);
  late final companion = _index.then(
    (index) => index.companion(extra.index == null ? index.glossary(extractor) : glossary),
  );
  ({int chapter, String anchor})? get body => extra.index == null ? glossary.body : extra.index!.body;
  String? noteText(int chapter, String path, String anchor) => extractor.noteText(path, anchor);

  @override
  bool get isAtEnd =>
      manifest.readingOrder.isNotEmpty &&
      curIndex.chapter == manifest.readingOrder.length - 1 &&
      curIndex.totalPage > 0 &&
      curIndex.page >= curIndex.totalPage - 1;

  EpubReaderBaseCubit(this.extra) : curIndex = extra.initialIndex;

  double progress(EpubReaderIndex index) => extra.progress.fraction(index);

  Future<void> releaseResources();

  @override
  Future<void> onWindowClose() async {
    await super.onWindowClose();
    // 副窗口卸载时由 close 释放；单窗口退出整个应用时需在进程结束前释放。
    if (!ReaderWindow.open) await releaseResources();
  }

  @override
  Future<void> close() async {
    await finishReading();
    await _bookmarkSubscription?.cancel();
    await super.close();
    await releaseResources();
  }

  void updateState();

  @override
  double get readingProgress => progress(curIndex);

  @override
  Map<String, dynamic>? get positionReport {
    final position = extra.progress.locator(curIndex);
    if (position == null) return null;
    final progression = BookProgression(
      device: Device(id: 'unused', name: 'Komga-reader'),
      locator: Locator(
        href: position.href.split('/').map(Uri.encodeComponent).join('/'),
        type: position.type,
        title: manifest.chapterTitle(curIndex.chapter),
        locations: position.locations,
      ),
      modified: DateTime.now().toUtc(),
    );
    return progression.toJson();
  }

  @override
  ReadCountType get countType => ReadCountType.word;
  @override
  String get recordPosition => curIndex.toStoredString();
  @override
  String get recordChapter => manifest.chapterTitle(curIndex.chapter);

  int get currentPageLength;

  void confirmBookEnd() {
    if (!isAtEnd || incognito) return;
    final length = currentPageLength;
    if (length > 0) countPage(length, last: true);
  }

  void addSessionReadWordCount(int length) => countPage(length);

  StreamSubscription<List<ReadBookmark>>? _bookmarkSubscription;
  List<ReadBookmark> bookmarks = const [];
  Map<int, List<ReadBookmark>> _byChapter = {};
  final _webMarks = <int, List<Map<String, dynamic>>>{};
  List<Map<String, dynamic>> webMarks(int chapter) => _webMarks.putIfAbsent(
    chapter,
    () => [
      for (final mark in chapterMarks(chapter)) {'uuid': mark.uuid, 'kind': mark.kind, 'content': mark.content, 'locator': location(mark)},
    ],
  );
  final _locations = <String, Map<String, dynamic>>{};
  void initialPositionMissing() => emit(InitialPositionMissing());

  List<ReadBookmark> chapterMarks(int chapter) => _byChapter[chapter] ?? const [];
  Map<String, dynamic> location(ReadBookmark mark) => _locations[mark.uuid]!;

  void watchBookmarks() {
    if (temporary) {
      updateState();
      return;
    }
    _bookmarkSubscription?.cancel();
    _bookmarkSubscription = DriftDB.instance.readBookmarkDao.watchBook(bookId).listen((rows) {
      _locations.clear();
      _webMarks.clear();
      final items = <ReadBookmark>[];
      for (final mark in rows) {
        final data = mark.location;
        final chapter = manifest.chapterForBookmark(mark.position, mark.positionName, data?['href']);
        if (chapter == null) continue;
        if (data != null) _locations[mark.uuid] = data;
        items.add(mark.copyWith(position: chapter));
      }
      items.sort((a, b) {
        final chapter = a.position.compareTo(b.position);
        return chapter != 0 ? chapter : ((_locations[a.uuid]?['start'] as int?) ?? -1).compareTo((_locations[b.uuid]?['start'] as int?) ?? -1);
      });
      bookmarks = List.unmodifiable(items);
      _byChapter = groupBy(items.where((mark) => _locations.containsKey(mark.uuid)), (mark) => mark.position);
      updateState();
    }, onError: (Object error) => emit(CommonLoadError.any(error)));
  }

  Future<void> addBookMark(String text, {required Map<String, dynamic> locator, String kind = 'highlight'}) async {
    if (temporary) {
      ReaderWindow.notice('临时阅读不保存书签和划线');
      return;
    }
    final chapter = curIndex.chapter;
    final start = locator['start'];
    if (chapterMarks(chapter).any((m) => m.kind == kind && location(m)['start'] == start && (kind == 'bookmark' || m.content == text))) {
      ReaderWindow.notice('这个位置已经收藏过了');
      return;
    }
    await DriftDB.instance.readBookmarkDao.insert(
      bookId: bookId,
      content: text,
      kind: kind,
      position: chapter,
      positionName: manifest.chapterTitle(chapter),
      locator: jsonEncode({...locator, 'href': manifest.readingOrder[chapter].getHrefWithoutResource()}),
    );
  }
}
