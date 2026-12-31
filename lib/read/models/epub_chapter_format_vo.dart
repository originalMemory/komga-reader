import 'dart:ui' show TextRange;

import 'package:komga_reader/common/db/drift_db.dart';
import 'package:equatable/equatable.dart';
import 'package:komga_reader/read/models/html_content.dart';
import 'package:komga_reader/read/models/epub_reader_index.dart';

typedef PageHighlight = ({ReadBookmark mark, TextRange range});

/// @author wuhb
/// @createdOn 2025/11/22
class EpubChapterFormatVo extends Equatable {
  final List<HtmlContent> contents;
  final int? rightStart;
  final EpubReaderIndex index;
  final String title;
  final double progress;
  final List<PageHighlight> highlights;
  final TextRange? match;
  final bool saved;
  final bool hasInteractiveContent;

  const EpubChapterFormatVo({
    required this.contents,
    this.rightStart,
    required this.index,
    required this.title,
    required this.progress,
    required this.highlights,
    this.match,
    required this.saved,
    required this.hasInteractiveContent,
  });

  @override
  List<Object?> get props => [contents, rightStart, index, title, progress, highlights, match, saved, hasInteractiveContent];
}

class EpubChapterWebVo extends Equatable {
  final EpubReaderIndex index;
  final String path;
  final String title;
  final double progress;
  final List<Map<String, dynamic>> notes;

  const EpubChapterWebVo({
    required this.index,
    required this.path,
    required this.title,
    required this.progress,
    required this.notes,
  });

  @override
  List<Object?> get props => [index, path, title, progress, notes];
}

/// 章节状态栏 VO
class ChapterStatusBarVo {
  final String title;
  final int page;
  final int totalPage;
  final double progress;

  const ChapterStatusBarVo({required this.title, required this.page, required this.totalPage, required this.progress});

  /// 从 EpubChapterFormatVo 创建
  factory ChapterStatusBarVo.fromFormatVo(EpubChapterFormatVo vo) {
    return ChapterStatusBarVo(
      title: vo.title,
      page: vo.index.page,
      totalPage: vo.index.totalPage,
      progress: vo.progress,
    );
  }

  /// 从 EpubChapterWebVo 创建
  factory ChapterStatusBarVo.fromWebVo(EpubChapterWebVo vo) {
    return ChapterStatusBarVo(
      title: vo.title,
      page: vo.index.page,
      totalPage: vo.index.totalPage,
      progress: vo.progress,
    );
  }
}
