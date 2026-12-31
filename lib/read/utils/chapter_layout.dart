import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/read/models/epub_chapter_format_vo.dart';
import 'package:komga_reader/read/models/html_content.dart';
import 'package:komga_reader/read/models/novel_read_config.dart';
import 'package:komga_reader/read/utils/book_layout.dart';
import 'package:komga_reader/read/utils/reader_fonts.dart';
import 'package:material_ui/material_ui.dart';

class ChapterLayout extends Equatable {
  final EpubReaderUiSettings settings = GlobalConstant.instance.epubReaderUiSettings;
  final String font = ReaderFonts.selected;
  late final bookLayout = BookLayout.forScreen(screen, GlobalConstant.instance.epubPageStyle(web: false));
  bool get spread => bookLayout?.spread ?? false;
  late final padding =
      bookLayout?.padding(top: top) ??
      EdgeInsets.fromLTRB(
        settings.paddingLeft,
        top + settings.paddingTop,
        settings.paddingRight,
        BookLayout.bottomStatusBarHeight + settings.paddingBottom,
      );
  final TextScaler scaler;
  final TextDirection direction;
  final Locale locale;
  final Size screen;
  final double top;
  final bool bold;

  ChapterLayout(BuildContext context)
    : scaler = MediaQuery.textScalerOf(context),
      direction = Directionality.of(context),
      locale = Localizations.localeOf(context),
      screen = MediaQuery.sizeOf(context),
      top = MediaQuery.paddingOf(context).top,
      bold = MediaQuery.boldTextOf(context);

  @override
  List<Object> get props => [settings, font, ?bookLayout?.style, scaler, direction, locale, screen, top, bold];

  // 正文按整字宽排版，余量平分到两侧，保留用户设置的左右边距差。
  late final double characterWidth = TextPainter.computeWidth(
    text: TextSpan(text: '汉', style: body),
    textDirection: direction,
    textScaler: scaler,
    locale: locale,
  );
  // 拖动窗口至极小尺寸时，至少保留缩进和一个汉字所需的测量宽度。
  late final double _availableWidth = max(
    3 * characterWidth,
    (screen.width - padding.horizontal - (bookLayout?.gap ?? 0)) / (spread ? 2 : 1),
  );
  late final double sideInset = _availableWidth % characterWidth / 2;
  late final double width = _availableWidth - sideInset * 2;
  double get height => max(scaler.scale(h1.fontSize!) * settings.lineSpacing, screen.height - padding.vertical);

  late final body = settings.getTextStyle().copyWith(
    fontFamily: font.isEmpty ? null : ReaderFonts.familyFor(font),
    fontWeight: bold ? FontWeight.bold : FontWeight.normal,
  );
  late final h1 = body.copyWith(fontSize: settings.fontSize * 1.35, fontWeight: FontWeight.bold);
  late final h2 = h1.copyWith(fontSize: settings.fontSize * 1.22);
  late final h3 = body.copyWith(fontSize: settings.fontSize * 1.14, fontWeight: FontWeight.w600);
  late final h4 = h3.copyWith(fontSize: settings.fontSize * 1.08);
  late final h5 = body.copyWith(fontWeight: FontWeight.w600);
  late final h6 = body.copyWith(fontSize: settings.fontSize * .95, fontWeight: FontWeight.w500);

  static const _mono = 'Menlo';
  static const _monoFallback = ['Consolas', 'monospace'];
  late final pre = caption.copyWith(fontFamily: _mono, fontFamilyFallback: _monoFallback);
  late final caption = body.copyWith(fontSize: settings.fontSize * .84);
  late final cell = body.copyWith(fontSize: settings.fontSize * .9);
  late final headerCell = cell.copyWith(fontWeight: FontWeight.w600);
  // 窄栏先收紧留白，尽量给每列留出两个表格字号的汉字。
  EdgeInsets cellPadding(int columns) {
    final spare = width / columns - characterWidth * 1.8;
    return EdgeInsets.symmetric(
      horizontal: (spare / 2).clamp(characterWidth * .2, characterWidth * .52),
      vertical: characterWidth * .38,
    );
  }

  late final tagPadding = EdgeInsets.symmetric(horizontal: characterWidth * .65, vertical: characterWidth * .13);
  late final tagGap = characterWidth * 1.1;

  double get listMarkerWidth => characterWidth * 1.8;

  double get afterwordPadding => characterWidth / 2;

  double inset(HtmlContent block) => switch (block.tag) {
    HtmlContentType.afterword => characterWidth * 2,
    HtmlContentType.h3 || HtmlContentType.h4 => characterWidth * .88,
    HtmlContentType.quote || HtmlContentType.aside => characterWidth,
    HtmlContentType.note when block.marker != null => listMarkerWidth,
    HtmlContentType.item => min(
      width - characterWidth * 2,
      listMarkerWidth + max(0, block.listDepth - 1) * characterWidth * 1.3,
    ),
    HtmlContentType.pre => characterWidth * 1.4,
    _ => 0,
  };

  TextStyle styleFor(HtmlContent block) => switch (block.tag) {
    HtmlContentType.h1 => h1,
    HtmlContentType.h2 || HtmlContentType.term => h2,
    HtmlContentType.h3 => h3,
    HtmlContentType.h4 => h4,
    HtmlContentType.h5 => h5,
    HtmlContentType.h6 => h6,
    HtmlContentType.cell => cell,
    HtmlContentType.headerCell => headerCell,
    HtmlContentType.summary || HtmlContentType.tableCaption => body.copyWith(fontWeight: FontWeight.w600),
    HtmlContentType.pre => pre,
    HtmlContentType.note => body.copyWith(fontSize: settings.fontSize * .88),
    HtmlContentType.aside || HtmlContentType.afterword => body.copyWith(fontSize: settings.fontSize * .93),
    HtmlContentType.caption || HtmlContentType.detail || HtmlContentType.tags => caption,
    _ => body,
  };

  TextSpan spanFor(
    HtmlContent block, {
    List<PageHighlight> highlights = const [],
    TextRange? match,
    Color? color,
    Color? accent,
    Color? secondary,
  }) {
    final base = styleFor(block);
    final style = color == null ? base : base.copyWith(color: color);
    final text = block.content;
    final limit = block.offset + text.length;
    if (match != null && (match.end <= block.offset || match.start >= limit)) match = null;
    if (match == null && block.runs.isEmpty && block.headingNumberEnd <= block.offset &&
        !highlights.any((h) => h.range.start < limit && h.range.end > block.offset)) {
      return TextSpan(text: block.indent + text, style: style);
    }
    final spans = <TextSpan>[if (block.indent.isNotEmpty) TextSpan(text: block.indent)];
    var i = 0, j = 0;
    var start = block.offset;
    // 样式与划线都已按正文位置排序，按两组边界切片，重叠处保留链接的点按目标。
    while (start < limit) {
      while (i < block.runs.length && block.runs[i].end <= start) {
        i++;
      }
      while (j < highlights.length && highlights[j].range.end <= start) {
        j++;
      }
      final run = i < block.runs.length ? block.runs[i] : null;
      final highlight = j < highlights.length ? highlights[j] : null;
      final active = run != null && run.start <= start;
      final marked = highlight != null && highlight.range.start <= start;
      final number = start < block.headingNumberEnd;
      var end = number ? min(limit, block.headingNumberEnd) : limit;
      if (run != null) end = min(end, active ? run.end : run.start);
      if (highlight != null) end = min(end, marked ? highlight.range.end : highlight.range.start);
      final found = match != null && start >= match.start && start < match.end;
      if (match != null && start < match.end) end = min(end, found ? match.end : match.start);
      var part = text.substring(start - block.offset, end - block.offset);
      final link = active ? run.link : null;
      final flags = active ? run.styles : const <InlineStyle>{};
      final ruby = flags.contains(InlineStyle.ruby);
      if (active && flags.contains(InlineStyle.bareRuby)) {
        if (start == run.start) part = '（$part';
        if (end == run.end) part = '$part）';
      }
      final backlink = flags.contains(InlineStyle.backlink);
      final sub = flags.contains(InlineStyle.subscript);
      final note = link?.note == true;
      final script = sub || flags.contains(InlineStyle.superscript) || note;
      final glossary = link?.glossary == true;
      final label = block.tag == HtmlContentType.profile && flags.contains(InlineStyle.bold);
      final insert = flags.contains(InlineStyle.insert);
      final code = flags.contains(InlineStyle.code);
      final foreground = glossary || number ? secondary : (link != null || label || insert ? accent : color);
      final ink = ruby ? foreground?.withValues(alpha: .72) : foreground;
      final size = base.fontSize!;
      final underline = marked || (link != null && !script && !backlink) || insert || flags.contains(InlineStyle.underline);
      final strike = flags.contains(InlineStyle.strike);
      final decoration = switch ((underline, strike)) {
        (true, true) => TextDecoration.combine(const [TextDecoration.underline, TextDecoration.lineThrough]),
        (true, false) => TextDecoration.underline,
        (false, true) => TextDecoration.lineThrough,
        _ => null,
      };
      final partStyle = TextStyle(
        fontWeight: number ? FontWeight.w500 : flags.contains(InlineStyle.bold) || backlink ? FontWeight.bold : null,
        letterSpacing: number ? (base.letterSpacing ?? 0) + size * .04 : null,
        fontStyle: flags.contains(InlineStyle.italic) ? FontStyle.italic : null,
        fontSize: switch (script) {
          true => size * (note ? .90 : .73),
          false when ruby => size * .76,
          false when number => size * .70,
          false when flags.contains(InlineStyle.small) => size * .82,
          _ => null,
        },
        fontFamily: code ? _mono : null,
        fontFamilyFallback: code ? _monoFallback : null,
        // 只偏移字形，不用 WidgetSpan 替换文字，选区与原文坐标保持一致。
        color: script && ink != null ? Colors.transparent : ink,
        shadows: script && ink != null
            ? [Shadow(color: ink, offset: Offset(0, scaler.scale(size) * (note ? -.22 : sub ? .15 : -.35)))]
            : null,
        decoration: decoration,
        decorationStyle: glossary && !marked ? TextDecorationStyle.dotted : null,
        decorationColor: decoration != null ? (marked ? accent : ink)?.withValues(alpha: .8) : null,
        decorationThickness: decoration != null ? .8 : null,
        backgroundColor: found ? const Color(0x88efb450) : switch (marked) {
          true => accent?.withValues(alpha: .16),
          false when flags.contains(InlineStyle.mark) => const Color(0x54efb450),
          false when code || backlink => accent?.withValues(alpha: .10),
          _ => null,
        },
      );
      spans.add(
        link == null
            ? TextSpan(text: part, style: partStyle, semanticsIdentifier: marked ? highlight.mark.uuid : null)
            : LinkSpan(link, text: part, style: partStyle),
      );
      start = end;
    }
    return TextSpan(style: style, children: spans);
  }

  double get captionGap => settings.paragraphSpacing * scaler.scale(caption.fontSize!);
  double get captionSpace => height / 3;
}

class LinkSpan extends TextSpan {
  final BookLink link;
  const LinkSpan(this.link, {required super.text, required super.style}) : super(mouseCursor: SystemMouseCursors.click);
}
