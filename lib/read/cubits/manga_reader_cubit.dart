import 'package:komga_reader/common/db/local_reading.dart';
import 'package:komga_reader/common/helper/book_agent.dart';
import 'package:komga_reader/common/model/book.dart';
import 'package:komga_reader/read/models/manga_pages.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/db/drift_db.dart';
import 'package:komga_reader/read/helper/reading_session.dart';
import 'package:komga_reader/read/models/epub_reader_index.dart';
import 'package:komga_reader/read/views/flip/enums.dart';
import 'package:komga_reader/read/models/reading_progress.dart';

import 'dart:async';
import 'dart:math' show min;

part 'manga_reader_state.dart';

/// 漫画阅读器参数
class MangaReaderExtra {
  final Book? book;
  final String bookName;
  final MangaPages pages;
  final LocalReading? local;
  final int initialPage;
  final bool incognito;
  final MangaDirection seriesDirection;
  final double? initialOffset;

  MangaReaderExtra({
    required Book book,
    required this.pages,
    required this.initialPage,
    this.incognito = false,
    required this.seriesDirection,
    this.initialOffset,
  }) : local = null,
       book = book,
       bookName = book.metadata.title.isEmpty ? book.name : book.metadata.title;

  MangaReaderExtra.local(this.pages, this.bookName, this.local)
    : book = null,
      initialPage = local?.mangaPage(pages.info) ?? 0,
      incognito = true,
      initialOffset = local?.mangaOffset,
      seriesDirection = pages.rtl ? MangaDirection.rightToLeft : MangaDirection.leftToRight;
}

/// @author wuhb
/// @createdOn 2025/11/26
/// 漫画阅读 Cubit
class MangaReaderCubit extends Cubit<MangaReaderLoaded> with ReadingSession {
  @override
  final Book? book;
  @override
  final bool incognito;
  final String bookName;

  @override
  final LocalReading? local;
  @override
  String get localResource => state.pages.info[state.spreadEnd - 1].fileName;
  @override
  String? get recordChapter => local == null ? null : '第 ${state.spreadEnd} / ${state.pages.length} 页';

  static String _seriesKey(Book book) => '${GlobalConstant.instance.accountKey}/${book.seriesId}';
  static String _splitKey(Book book) => 'mangaSplit/${GlobalConstant.instance.accountKey}/${book.id}';

  MangaReaderCubit(MangaReaderExtra extra)
    : _scrollFraction = extra.initialOffset ?? 0,
      local = extra.local,
      book = extra.book,
      bookName = extra.bookName,
      incognito = extra.incognito,
      super(_initial(extra)) {
    if (!incognito) {
      _bookmarkSubscription = DriftDB.instance.readBookmarkDao.watchBook(book!.id).listen((marks) {
        emit(state.copyWith(bookmarks: marks));
      });
    }
    if (!incognito || local != null) startRecord();
  }

  static MangaReaderLoaded _initial(MangaReaderExtra extra) {
    final prefs = GlobalConstant.instance;
    final box = prefs.commonBox;
    final book = extra.book;
    final series = book == null ? null : _seriesKey(book);
    final direction = series == null ? null : box.get('mangaDirection/$series');
    return MangaReaderLoaded(
      pairs: MangaPairs(
        extra.pages,
        coverAlone: series != null && box.get('mangaCover/$series') == true,
        split: book == null ? null : box.get(_splitKey(book)),
      ),
      direction: extra.incognito && extra.initialOffset != null
          ? MangaDirection.continuous
          : MangaDirection.values.asNameMap()[direction] ?? MangaDirection.auto,
      page: extra.initialPage,
      pageMode: prefs.mangaPageMode,
      stripWidth: prefs.mangaStripWidth,
      flipType: prefs.mangaFlipType,
      fixedNightMode: prefs.mangaFixedNightMode,
      trimMargins: book != null && box.get('mangaTrim/${book.seriesId}') == true,
      seriesDirection: extra.seriesDirection,
    );
  }

  @override
  ReadCountType get countType => ReadCountType.page;

  double _scrollFraction;
  double get scrollFraction => _scrollFraction;

  @override
  String get recordPosition {
    if (!state.continuous) return EpubReaderIndex.encodeStored(state.spreadEnd - 1, 0, 1);
    // 续读时四舍五入还原原刻度，最后一格仅留给真正触底的位置。
    final step = scrollFraction == 1 ? mangaScrollSteps : min((scrollFraction * mangaScrollSteps).round(), mangaScrollSteps - 1);
    return EpubReaderIndex.encodeStored(state.page, step, mangaScrollSteps + 1);
  }

  @override
  bool get isAtEnd => state.spreadEnd == state.pages.length && (!state.continuous || scrollFraction == 1);

  @override
  Map<String, dynamic>? get positionReport {
    // 末图仍在阅读时保留本机精确位置，触底后由 ReadingSession 单独上报已读。
    if (state.continuous && state.spreadEnd == state.pages.length) return null;
    return {'page': state.spreadEnd};
  }

  @override
  double get readingProgress => (state.continuous ? state.page + scrollFraction : state.spreadEnd) / state.pages.length;

  @override
  Future<void> close() async {
    state.pages.close();
    await finishReading();
    await _bookmarkSubscription?.cancel();
    await super.close();
  }

  void switchToNextPage() => switchToPage(state.spreadEnd);

  void switchToPrevPage() {
    if (state.previous >= 0) switchToPage(state.previous);
  }

  var _lastSpread = (start: 0, end: 0);

  void _countSpread({bool last = false}) {
    // 重新配对可能带入上一屏的一页，只排除这部分重叠，回翻仍计数。
    final current = state.rangeAt(state.page);
    var count = 0;
    for (var i = current.start; i < current.end; i++) {
      if (i < _lastSpread.start || i >= _lastSpread.end) count++;
    }
    countPage(count, last: last);
    if (!last) _lastSpread = current;
  }

  void confirmBookEnd() => _countSpread(last: true);

  void switchToPage(int page, {double fraction = 0}) {
    if (state.continuous && scrollFraction != fraction) didTurnPage();
    _scrollFraction = fraction;
    if (page == state.page) return;
    final next = state.copyWith(page: page.clamp(0, state.pages.length - 1));
    if (next.spreadStart != state.spreadStart) {
      didTurnPage();
      _countSpread();
    }
    emit(next);
  }

  StreamSubscription<List<ReadBookmark>>? _bookmarkSubscription;

  ReadBookmark? get currentBookmark => state.bookmarks.where((mark) => state.showsPage(mark.position)).firstOrNull;

  Future<void> toggleBookmark() async {
    if (incognito) return;
    final mark = currentBookmark;
    if (mark != null) {
      await BookAgent.instance.deleteBookmark(mark);
      return;
    }
    await DriftDB.instance.readBookmarkDao.insert(
      bookId: book!.id,
      kind: 'bookmark',
      content: '第 ${state.page + 1} 页',
      positionName: bookName,
      position: state.page,
    );
  }

  void setDirection(MangaDirection value) {
    if (book case final current?) {
      final box = GlobalConstant.instance.commonBox;
      final key = 'mangaDirection/${_seriesKey(current)}';
      value == MangaDirection.auto ? box.delete(key) : box.put(key, value.name);
    }
    emit(state.copyWith(direction: value));
  }

  void setCoverAlone(bool value) {
    if (book case final current?) {
      final box = GlobalConstant.instance.commonBox;
      box.put('mangaCover/${_seriesKey(current)}', value);
      box.delete(_splitKey(current));
    }
    emit(state.copyWith(pairs: MangaPairs(state.pages, coverAlone: value)));
  }

  void toggleSplit() {
    final split = state.pairs.split == null ? state.spreadStart : null;
    if (book case final current?) {
      final box = GlobalConstant.instance.commonBox;
      split == null ? box.delete(_splitKey(current)) : box.put(_splitKey(current), split);
    }
    emit(
      state.copyWith(
        pairs: MangaPairs(state.pages, coverAlone: state.pairs.coverAlone, split: split),
      ),
    );
  }

  void setFlipType(FlipAnimType type) {
    GlobalConstant.instance.mangaFlipType = type;
    emit(state.copyWith(flipType: type));
  }

  void setTrimMargins(bool enabled) {
    if (book?.seriesId case final id?) GlobalConstant.instance.commonBox.put('mangaTrim/$id', enabled);
    emit(state.copyWith(trimMargins: enabled));
  }

  void setFixedNightMode(bool value) {
    GlobalConstant.instance.mangaFixedNightMode = value;
    emit(state.copyWith(fixedNightMode: value));
  }

  void previewStripWidth(int width) {
    if (width != state.stripWidth) emit(state.copyWith(stripWidth: width));
  }

  void saveStripWidth(int width) {
    previewStripWidth(width);
    final prefs = GlobalConstant.instance;
    if (width != prefs.mangaStripWidth) prefs.mangaStripWidth = width;
  }

  void setPageMode(PageMode mode, {bool save = true}) {
    if (save) GlobalConstant.instance.mangaPageMode = mode;
    emit(state.copyWith(pageMode: mode));
  }
}
