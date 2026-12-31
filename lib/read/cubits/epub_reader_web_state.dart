part of 'epub_reader_web_cubit.dart';

/// EPUB 阅读器加载完成状态
class EpubReaderWebLoaded extends CommonLoaded {
  final EpubManifest manifest;
  final List<ReadBookmark> bookmarks;
  final bool? hasBookmark;
  final EpubHistory history;
  final EpubChapterWebVo curVo;

  EpubReaderWebLoaded({
    required this.manifest,
    required this.bookmarks,
    required this.hasBookmark,
    required this.history,
    required this.curVo,
  });

  @override
  List<Object?> get props => [manifest, bookmarks, hasBookmark, curVo, history];
}
