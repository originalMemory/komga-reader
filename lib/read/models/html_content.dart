import 'dart:typed_data';

import 'package:collection/collection.dart';
import 'package:equatable/equatable.dart';
import 'package:material_ui/material_ui.dart';

enum HtmlContentType {
  h1(.6),
  h2(.5),
  h3(.4),
  h4(.3),
  h5(.2),
  h6(.1),
  img,
  media,
  portrait,
  text,
  pre,
  quote,
  aside,
  afterword,
  note,
  item,
  caption,
  tableCaption,
  cell,
  headerCell,
  tags,
  rule,
  term,
  profile,
  summary,
  detail;

  const HtmlContentType([this.headingGap = 0]);

  /// 标题前额外的留白（em），标题后取一半。
  final double headingGap;
  bool get isHeading => headingGap > 0;
  bool get isCell => this == cell || this == headerCell;
  bool get hasTopRule => this == note || this == afterword;
}

enum InlineStyle { bold, italic, superscript, subscript, underline, strike, insert, mark, small, code, ruby, bareRuby, backlink }

// 表格沿用逐格的原文偏移，只在每行首格记录布局信息。
typedef HtmlTableRow = ({int columns, int index, int total, bool header, bool footer});
typedef EpubClip = ({String path, String? poster, bool video, String title});
typedef BookLink = ({String href, bool note, bool glossary});
typedef InlineRun = ({int start, int end, Set<InlineStyle> styles, BookLink? link});
typedef ChapterContent = ({List<HtmlContent> blocks, Map<String, int> anchors, Map<String, String> notes});

class HtmlContent extends Equatable {
  final HtmlContentType tag;
  final String content;

  // 章节正文的 UTF-16 坐标。分页切片只移动 offset，继续共享原段落的样式范围。
  final int offset;
  final int headingNumberEnd;
  final List<InlineRun> runs;
  final HtmlTableRow? row;
  final String? marker;
  final EpubClip? media;
  final String? imageTitle;
  final int lineBreaks;
  final int listDepth;
  final BookLink? imageLink;
  final String? originalImagePath;
  final Uint8List? imageBytes;
  final bool isContinuation;
  final Size size;
  final double paddingTop;

  bool get isImage => tag == HtmlContentType.img || tag == HtmlContentType.portrait;

  int get textLength => isImage ? 0 : content.length;
  String get bookmarkText => isImage || media != null ? '\uFFFC' : content;
  String get indent => tag == HtmlContentType.text && !isContinuation && lineBreaks == 0 ? '　　' : '';

  // 原书的 rp 已经在正文里。切片从读音中间开始或结束时，只补属于该片的括号。
  Iterable<(int, String)> rubyBracketsIn(int start, int end) sync* {
    for (final run in runs) {
      if (run.start >= end) break;
      if (run.end <= start || !run.styles.contains(InlineStyle.bareRuby)) continue;
      if (run.start >= start) yield (run.start - start, '（');
      if (run.end <= end) yield (run.end - start, '）');
    }
  }

  List<(int, String)> get rubyBrackets {
    if (runs.isEmpty) return const [];
    return [for (final (i, (at, glyph)) in rubyBracketsIn(offset, offset + content.length).indexed) (at + i, glyph)];
  }

  const HtmlContent({
    required this.tag,
    required this.content,
    this.offset = 0,
    this.headingNumberEnd = 0,
    this.runs = const [],
    this.row,
    this.marker,
    this.media,
    this.imageTitle,
    this.lineBreaks = 0,
    this.listDepth = 0,
    this.imageLink,
    this.originalImagePath,
    this.imageBytes,
    this.isContinuation = false,
    this.size = Size.zero,
    this.paddingTop = 0.0,
  });

  @override
  List<Object?> get props => [
    tag,
    content,
    offset,
    headingNumberEnd,
    runs,
    row,
    marker,
    media,
    imageTitle,
    lineBreaks,
    listDepth,
    imageLink,
    originalImagePath,
    imageBytes,
    isContinuation,
    size,
    paddingTop,
  ];

  HtmlContent copyWith({
    HtmlContentType? tag,
    List<InlineRun>? runs,
    String? content,
    int? offset,
    bool flattenRow = false,
    BookLink? imageLink,
    String? originalImagePath,
    String? imageTitle,
    bool? isContinuation,
    Size? size,
    double? paddingTop,
  }) => HtmlContent(
    tag: tag ?? this.tag,
    content: content ?? this.content,
    offset: offset ?? this.offset,
    headingNumberEnd: headingNumberEnd,
    runs: runs ?? this.runs,
    row: flattenRow ? null : row,
    marker: marker,
    media: media,
    imageTitle: imageTitle ?? this.imageTitle,
    lineBreaks: lineBreaks,
    listDepth: listDepth,
    imageLink: imageLink ?? this.imageLink,
    originalImagePath: originalImagePath ?? this.originalImagePath,
    imageBytes: imageBytes,
    isContinuation: isContinuation ?? this.isContinuation,
    size: size ?? this.size,
    paddingTop: paddingTop ?? this.paddingTop,
  );
}

extension RubyOffsets on List<(int, String)> {
  // UTF-16 边界左侧每个补出的括号占一个显示位置，不占原文位置。
  int sourceOffset(int display) => isEmpty ? display : display - lowerBoundBy((display, ''), (item) => item.$1);
}
