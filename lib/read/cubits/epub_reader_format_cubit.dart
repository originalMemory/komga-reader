import 'dart:async';
import 'dart:io';
import 'dart:ui' show TextRange;

import 'package:archive/archive.dart';
import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show StringCharacters;
import 'package:komga_reader/common/bloc/base_state.dart';
import 'package:komga_reader/common/db/drift_db.dart';
import 'package:komga_reader/common/db/read_bookmark_dao.dart';
import 'package:komga_reader/common/model/epub_manifest.dart';
import 'package:komga_reader/common/platform_value.dart';
import 'package:komga_reader/read/cubits/epub_reader_base_cubit.dart';
import 'package:komga_reader/read/models/epub_chapter_format_vo.dart';
import 'package:komga_reader/read/models/epub_reader_index.dart';
import 'package:komga_reader/read/models/epub_search.dart';
import 'package:komga_reader/read/models/formatted_chapter.dart';
import 'package:komga_reader/read/utils/chapter_layout.dart';
import 'package:komga_reader/read/utils/chapter_paginator.dart';
import 'package:komga_reader/read/utils/epub_html_extractor.dart';
import 'package:komga_reader/read/utils/reader_fonts.dart';

part 'epub_reader_format_state.dart';

class EpubReaderFormatCubit extends EpubReaderBaseCubit {
  late ChapterLayout _layout;
  final _chapterCache = <int, FormattedChapter>{};
  final _pending = <int, Future<FormattedChapter?>>{};
  bool get _needsAdjacentPages => !isDesktop || _layout.spread;
  int _navigation = 0;
  TextRange? _match;

  EpubHtmlExtractor? _extractor;
  @override
  EpubHtmlExtractor get extractor => _extractor!;

  @override
  Future<void> releaseResources() async => _extractor?.close();

  EpubReaderFormatCubit(super.extra);

  FormattedChapter get currentChapter => _chapterCache[curIndex.chapter]!;

  int _pageCount(int index) {
    final chapter = _chapterCache[index];
    return chapter != null && chapter.layout == _layout ? chapter.pageCount : 0;
  }

  EpubReaderIndex _indexAt(int chapter, int page, {int? offset}) {
    final formatted = _chapterCache[chapter]!;
    return EpubReaderIndex(
      chapter: chapter,
      page: page,
      totalPage: formatted.pageCount,
      textOffset: offset ?? formatted.offsetAt(page),
    );
  }

  EpubReaderIndex? _adjacentIndex({required bool forward}) {
    final step = forward ? 1 : -1;
    final page = curIndex.page + step;
    if (page >= 0 && page < curIndex.totalPage) return _indexAt(curIndex.chapter, page);
    final chapter = curIndex.chapter + step;
    final total = _pageCount(chapter);
    if (total == 0) return null;
    return _indexAt(chapter, forward ? 0 : total - 1);
  }

  EpubChapterFormatVo _getChapterFormatVo(EpubReaderIndex index) {
    final chapter = _chapterCache[index.chapter]!;
    final contents = chapter.contentsAt(index.page);
    final highlights = <PageHighlight>[];
    var saved = false;
    if (contents.isNotEmpty) {
      final start = contents.first.offset;
      final end = contents.last.offset + contents.last.bookmarkText.length;
      for (final bookmark in chapterMarks(index.chapter)) {
        final range = chapter.rangeOf(bookmark, location(bookmark));
        if (range == null || range.start >= end) continue;
        if (bookmark.kind == 'bookmark') {
          if (range.start >= start) saved = true;
        } else if (range.end > start) {
          highlights.add((mark: bookmark, range: range));
        }
      }
      highlights.sort((a, b) => a.range.start.compareTo(b.range.start));
    }
    return EpubChapterFormatVo(
      contents: contents,
      rightStart: chapter.rightStart(index.page),
      index: index,
      title: manifest.chapterTitle(index.chapter),
      progress: progress(index),
      highlights: highlights,
      match: index == curIndex ? _match : null,
      saved: saved,
      hasInteractiveContent: contents.any(
        (block) =>
            block.media != null || block.isImage ||
            block.runs.any(
              (run) => run.link != null && run.start < block.offset + block.content.length && run.end > block.offset,
            ),
      ),
    );
  }

  @override
  Future load() async {
    try {
      await ReaderFonts.restore();
      if (isClosed) return;
      _extractor = EpubHtmlExtractor(extra.localArchive ?? ZipDecoder().decodeBytes(await File(extra.epubPath).readAsBytes(), throwOnError: true));
      final chapter = await _prepare(curIndex.chapter);
      if (chapter == null || isClosed) return;
      final mark = extra.initialBookmark;
      final offset = mark == null
          ? chapter.content.anchors[extra.initialAnchor] ?? curIndex.textOffset
          : mark.location == null
          ? 0
          : chapter.rangeOf(mark, mark.location!)?.start;
      if ((mark != null && offset == null) ||
          (extra.fromHistory && offset != null && offset > chapter.bookmarkText.source.length)) {
        initialPositionMissing();
        return;
      }
      final page = offset == null ? curIndex.pageFor(chapter.pageCount) : chapter.pageAt(offset);
      curIndex = _indexAt(curIndex.chapter, page, offset: offset);
      startRecord();
      watchBookmarks();
      if (chapter.layout != _layout) {
        await updateLayout(_layout);
      } else {
        _preloadNearbyChapters();
      }
    } catch (e) {
      if (kDebugMode) debugPrint('加载章节内容失败: $e');
      emit(CommonLoadError.any(e));
    }
  }

  Future<void> selectBookmark(ReadBookmark bookmark) => _jump(bookmark.position, bookmark: bookmark);

  Future<bool> prepareAdjacent(bool forward) async {
    if (_adjacentIndex(forward: forward) != null) return true;
    final start = curIndex;
    final target = start.chapter + (forward ? 1 : -1);
    if (target < 0 || target >= manifest.readingOrder.length) return false;
    try {
      // 已在预加载的章节由 _preload 通知视图。
      final preloading = _pending.containsKey(target);
      final chapter = await _prepare(target);
      if (chapter == null || isClosed || start != curIndex) return false;
      if (!preloading) updateState();
      return true;
    } catch (error) {
      if (!isClosed) emit(CommonNotify.error('加载章节失败：$error'));
      return false;
    }
  }

  void turnPage({required bool forward}) {
    final index = _adjacentIndex(forward: forward);
    if (index != null) {
      _navigation++;
      _switchToIndex(index);
      return;
    }
    final target = curIndex.chapter + (forward ? 1 : -1);
    if (target >= 0 && target < manifest.readingOrder.length) {
      trackTurn(_jump(target, move: EpubMove.turn, lastPage: !forward));
    }
  }

  Future<void> restorePosition(EpubReaderIndex target, EpubMove move) =>
      _jump(target.chapter, move: move, returnOffset: target.textOffset);

  @override
  String? noteText(int chapter, String path, String anchor) {
    _navigation++;
    return _chapterCache[chapter]?.content.notes[anchor] ?? super.noteText(chapter, path, anchor);
  }

  Future<void> jumpToLink(int chapter, String anchor, ValueChanged<String> onNote, {EpubMove move = EpubMove.jump}) =>
      _jump(chapter, move: move, link: (anchor: anchor, onNote: onNote));

  Future<void> jumpToSearch(EpubSearchHit hit) => _jump(hit.chapter, hit: hit);

  Future<void> _jump(
    int index, {
    ReadBookmark? bookmark,
    EpubSearchHit? hit,
    EpubMove move = EpubMove.jump,
    bool lastPage = false,
    ({String anchor, ValueChanged<String> onNote})? link,
    int? returnOffset,
  }) async {
    final request = ++_navigation;
    _pending.removeWhere((i, _) => i != index && (i - curIndex.chapter).abs() > 1);
    try {
      FormattedChapter? source;
      int? offset = link == null ? returnOffset : 0;
      TextRange? match;
      if (hit != null || bookmark != null || link?.anchor.isNotEmpty == true) {
        source = _chapterCache[index] ?? await (_pending[index] ?? _extract(index));
        if (source == null || isClosed || request != _navigation) return;
        if (hit != null) {
          match = source.bookmarkText.locate(hit.content, hit.locator);
          offset = match?.start;
        } else if (bookmark != null) {
          offset = bookmark.location == null
              ? 0
              : source.rangeOf(bookmark, location(bookmark))?.start;
        } else if (link != null) {
          final note = source.content.notes[link.anchor];
          if (note != null) return link.onNote(note);
          offset = source.content.anchors[link.anchor];
        }
        if (offset == null) {
          emit(CommonNotify.error(hit != null ? '未找到搜索原文' : bookmark != null ? '未找到书签原文' : '未找到链接目标'));
          return;
        }
      }
      final chapter = await _prepare(index, source: source);
      if (chapter == null || isClosed || request != _navigation) return;
      final total = chapter.pageCount;
      final page = offset != null ? chapter.pageAt(offset) : (lastPage ? total - 1 : 0);
      final target = _indexAt(index, page, offset: offset);
      commitMove(move, target);
      _switchToIndex(target, match: match);
    } catch (error) {
      if (!isClosed && request == _navigation) emit(CommonNotify.error(link == null ? '加载章节失败：$error' : '未找到链接目标'));
    }
  }

  void _switchToIndex(EpubReaderIndex index, {TextRange? match}) {
    _match = match;
    if (index == curIndex) return updateState();
    if (index.chapter != curIndex.chapter || index.page != curIndex.page) {
      didTurnPage();
      addSessionReadWordCount(currentPageLength);
    }
    curIndex = index;

    _chapterCache.removeWhere((i, _) => (i - index.chapter).abs() > 1);
    _pending.removeWhere((i, _) => (i - index.chapter).abs() > 1);
    updateState();
    _preloadNearbyChapters();
  }

  @override
  void updateState() {
    if (isClosed) return;
    final prev = _needsAdjacentPages ? _adjacentIndex(forward: false) : null;
    final next = _needsAdjacentPages ? _adjacentIndex(forward: true) : null;
    emit(
      EpubReaderFormatLoaded(
        manifest: manifest,
        curIndex: curIndex,
        history: history,
        curChapterFormatVo: _getChapterFormatVo(curIndex),
        nextChapterFormatVo: next == null ? null : _getChapterFormatVo(next),
        prevChapterFormatVo: prev == null ? null : _getChapterFormatVo(prev),
        bookmarks: bookmarks,
        layout: currentChapter.layout,
      ),
    );
  }

  Future<FormattedChapter> _extract(int index) async =>
      FormattedChapter(await extractor.extractContent(manifest.readingOrder[index].resourcePath));

  Future<FormattedChapter?> _prepare(int index, {FormattedChapter? source}) {
    final cached = _chapterCache[index];
    if (cached?.layout == _layout) return Future.value(cached);
    return _pending.putIfAbsent(index, () {
      final layout = _layout;
      late final Future<FormattedChapter?> task;
      bool cancelled() => isClosed || _pending[index] != task;

      task =
          Future<FormattedChapter?>(() async {
            if (cancelled()) return null;
            final chapter = cached ?? source ?? await _extract(index);
            if (cancelled()) return null;
            final pages = await ChapterPaginator(layout, chapter.blocks, cancelled: cancelled).paginate();
            if (pages == null) return null;
            chapter.applyLayout(layout, pages);
            return _chapterCache[index] = chapter;
          }).whenComplete(() {
            if (_pending[index] == task) _pending.remove(index);
          });
      return task;
    });
  }

  void _preloadNearbyChapters() {
    final current = curIndex.chapter;
    if (curIndex.page <= 1) _preload(current - 1);
    if (curIndex.page >= curIndex.totalPage - 2) _preload(current + 1);
  }

  Future<void> _preload(int index) async {
    if (index < 0 || index >= manifest.readingOrder.length) return;
    if (_pageCount(index) > 0 || _pending.containsKey(index)) return;
    try {
      final chapter = await _prepare(index);
      if (chapter == null) return;
      final atStart = curIndex.page == 0 && index == curIndex.chapter - 1;
      final atEnd = curIndex.page == curIndex.totalPage - 1 && index == curIndex.chapter + 1;
      if (_needsAdjacentPages && (atStart || atEnd)) updateState();
    } catch (_) {
      // 实际翻到该章时会重新加载并提示错误。
    }
  }

  Future<void> updateLayout(ChapterLayout layout) async {
    final chapter = _chapterCache[curIndex.chapter];
    if (chapter == null) {
      _layout = layout;
      return;
    }
    if (_layout == layout && (chapter.layout == layout || _pending.containsKey(curIndex.chapter))) return;
    _layout = layout;
    _pending.clear();
    final updated = await _prepare(curIndex.chapter);
    if (updated == null || isClosed || chapter != _chapterCache[curIndex.chapter]) return;
    final offset = curIndex.textOffset!;
    curIndex = _indexAt(curIndex.chapter, updated.pageAt(offset), offset: offset);
    updateState();
    _preloadNearbyChapters();
  }

  @override
  int get currentPageLength =>
      currentChapter.contentsAt(curIndex.page).fold<int>(0, (sum, block) => sum + block.textLength);

  void quickBookmark() {
    final first = currentChapter.contentsAt(curIndex.page).firstWhereOrNull((b) => b.bookmarkText.isNotEmpty);
    if (first != null) {
      addTextBookmark(first.bookmarkText.characters.take(24).toString(), first.offset, kind: 'bookmark');
    }
  }

  void addTextBookmark(String text, int offset, {String kind = 'highlight'}) {
    addBookMark(text, locator: currentChapter.bookmarkText.locator(offset, text), kind: kind);
  }
}
