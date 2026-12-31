import 'package:komga_reader/read/utils/epub_html_extractor.dart';
import 'package:flutter/foundation.dart';
import 'package:komga_reader/common/bloc/base_state.dart';
import 'package:komga_reader/common/db/drift_db.dart';
import 'package:komga_reader/common/db/read_bookmark_dao.dart';
import 'package:komga_reader/common/model/epub_manifest.dart';
import 'package:komga_reader/read/cubits/epub_reader_base_cubit.dart';
import 'package:komga_reader/read/models/epub_chapter_format_vo.dart';
import 'package:komga_reader/read/models/epub_reader_index.dart';
import 'package:komga_reader/read/widgets/epub_server_files.dart';

part 'epub_reader_web_state.dart';

class EpubReaderWebCubit extends EpubReaderBaseCubit {
  EpubServerFiles? _server;
  EpubServerFiles get server => _server!;
  bool _firstLayout = true;
  int _pageLength = 0;
  bool? _hasBookmark;

  ReadBookmark? get initialBookmark => _firstLayout && extra.initialBookmark?.location != null
      ? extra.initialBookmark : null;

  bool get restoringHistory => _firstLayout && extra.fromHistory;

  String? get initialAnchor => _firstLayout && extra.initialAnchor.isNotEmpty ? extra.initialAnchor : null;

  @override
  EpubHtmlExtractor get extractor => server.extractor;

  @override
  int get currentPageLength => _pageLength;

  EpubReaderWebCubit(super.extra);

  @override
  Future load() async {
    try {
      final files = await EpubServerFiles.open(extra.epubPath, manifest, extra.localArchive);
      if (isClosed) return await files.close();
      _server = files;
      watchBookmarks();
    } catch (e) {
      if (kDebugMode) debugPrint('加载章节内容失败: $e');
      await _server?.close();
      _server = null;
      if (!isClosed) emit(CommonLoadError.any(e));
    }
  }

  void pageReady(EpubReaderIndex page, {required int length, required bool saved, required bool turn}) {
    // 首次排版完成后才能确定真实起点。
    final first = _firstLayout;
    final moved = page.chapter != curIndex.chapter || page.page != curIndex.page;
    if (moved && turn && !first) {
      didTurnPage();
      addSessionReadWordCount(_pageLength);
    }
    _pageLength = length;
    _hasBookmark = saved;
    curIndex = page;
    _firstLayout = false;
    updateState();
    if (first) startRecord();
  }

  @override
  void updateState() {
    if (isClosed) return;
    emit(
      EpubReaderWebLoaded(manifest: manifest, bookmarks: bookmarks, hasBookmark: _hasBookmark, history: history, curVo: pageFor(curIndex)),
    );
  }

  EpubChapterWebVo pageFor(EpubReaderIndex index) {
    final path = server.chapters[index.chapter];

    return EpubChapterWebVo(
      index: index,
      path: path,
      title: manifest.chapterTitle(index.chapter),
      progress: progress(index),
      notes: webMarks(index.chapter),
    );
  }

  EpubChapterWebVo? adjacent(bool forward) {
    final page = curIndex.page + (forward ? 1 : -1);
    if (page >= 0 && page < curIndex.totalPage) {
      return pageFor(EpubReaderIndex(chapter: curIndex.chapter, page: page, totalPage: curIndex.totalPage));
    }
    final chapter = curIndex.chapter + (forward ? 1 : -1);
    if (chapter < 0 || chapter >= server.chapters.length) return null;
    // 上一章可能尚未排版，-1 交给网页按实际页数定位末页。
    return pageFor(EpubReaderIndex(chapter: chapter, page: forward ? 0 : -1, totalPage: 0));
  }

  @override
  Future<void> releaseResources() async => _server?.close();
}
