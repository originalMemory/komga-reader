part of 'epub_reader_format_cubit.dart';

/// EPUB 阅读器加载完成状态
class EpubReaderFormatLoaded extends CommonLoaded {
  final EpubManifest manifest;
  final EpubReaderIndex curIndex;
  final EpubChapterFormatVo curChapterFormatVo;
  final EpubChapterFormatVo? nextChapterFormatVo;
  final EpubChapterFormatVo? prevChapterFormatVo;
  final List<ReadBookmark> bookmarks;
  final ChapterLayout layout;
  final EpubHistory history;

  EpubReaderFormatLoaded({
    required this.manifest,
    required this.curIndex,
    required this.curChapterFormatVo,
    required this.nextChapterFormatVo,
    required this.prevChapterFormatVo,
    required this.bookmarks,
    required this.layout,
    required this.history,
  });

  @override
  List<Object?> get props => [
    manifest,
    curIndex,
    curChapterFormatVo,
    nextChapterFormatVo,
    prevChapterFormatVo,
    bookmarks,
    layout,
    history,
  ];
}
