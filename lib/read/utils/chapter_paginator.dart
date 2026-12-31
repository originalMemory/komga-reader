import 'dart:math';

import 'package:komga_reader/read/models/html_content.dart';
import 'package:komga_reader/read/utils/chapter_layout.dart';
import 'package:material_ui/material_ui.dart';

/// 每次排版独占测量器和页列表，避免预加载与重排相互覆盖。
class ChapterPaginator {
  final ChapterLayout layout;
  final List<HtmlContent> blocks;
  final bool Function() cancelled;
  final TextPainter _painter;
  final _pages = [<HtmlContent>[]];
  final _budget = Stopwatch();
  late double _remaining = layout.height;
  List<double> _widths = const [];

  ChapterPaginator(this.layout, this.blocks, {required this.cancelled})
    : _painter = TextPainter(textDirection: layout.direction, textScaler: layout.scaler, locale: layout.locale);

  Future<List<List<HtmlContent>>?> paginate() async {
    _budget.start();
    try {
      var i = 0;
      while (i < blocks.length) {
        if (_budget.elapsedMilliseconds >= 6 && await _yieldAndCheckCancellation()) return null;
        var block = blocks[i];
        var gap = 0.0;
        if (_pages.last.isNotEmpty) {
          final spacing = layout.settings.paragraphSpacing * layout.scaler.scale(layout.styleFor(block).fontSize!);
          gap = spacing + layout.characterWidth * max(block.tag.headingGap, _pages.last.last.tag.headingGap / 2);
          if (block.tag.hasTopRule && _pages.last.last.tag != block.tag) gap += layout.characterWidth * .65;
        }
        if (block.row case final row?) {
          if (row.index == 0) {
            final widths = await _measureColumns(i, row);
            if (widths == null) return null;
            _widths = widths;
          }
          if (_placeRow(i, row, gap)) {
            i += row.columns;
            continue;
          }
          block = block.copyWith(flattenRow: true);
        }
        if (block.isImage || block.media != null || block.tag == HtmlContentType.rule) {
          i += _placeBlock(i, gap);
          continue;
        }
        if (block.tag == HtmlContentType.tags) {
          _placeTags(block, gap);
        } else {
          if (block.tag == HtmlContentType.term && _pages.last.isNotEmpty) {
            if (_remaining < layout.height * .25 && !_pages.last.last.tag.isHeading) _newPage();
            gap = _pages.last.isEmpty ? 0 : gap + layout.characterWidth * .55;
          }
          _measure(block);
          if (block.lineBreaks > 0) gap = (block.lineBreaks - 1) * _painter.preferredLineHeight;
          _placeMeasuredText(block, gap);
        }
        i++;
      }
      return _pages;
    } finally {
      _painter.dispose();
    }
  }

  Future<bool> _yieldAndCheckCancellation() async {
    await Future<void>.delayed(Duration.zero);
    _budget.reset();
    return cancelled();
  }

  void _newPage() {
    _pages.add([]);
    _remaining = layout.height;
  }

  // 按下一行或不可拆分块的实际高度换栏。能放下时把栏末连续标题、表题一起带走。
  double _makeRoom(double height, double gap) {
    final page = _pages.last;
    if (page.isEmpty || gap + height <= _remaining) return gap;
    var first = page.length;
    var needed = gap + height;
    while (first > 1) {
      final title = page[first - 1];
      if (!title.tag.isHeading && title.tag != HtmlContentType.tableCaption) break;
      if (title.isContinuation || needed + title.size.height > layout.height) break;
      needed += title.size.height + title.paddingTop;
      first--;
    }
    _newPage();
    if (first == page.length) return 0;
    _append(page[first].copyWith(paddingTop: 0));
    for (var i = first + 1; i < page.length; i++) {
      _append(page[i]);
    }
    page.removeRange(first, page.length);
    return gap;
  }

  void _append(HtmlContent placed) {
    _pages.last.add(placed);
    _remaining -= placed.paddingTop + placed.size.height;
  }

  void _measure(HtmlContent block, [double? maxWidth]) {
    _painter
      ..strutStyle = StrutStyle.fromTextStyle(layout.styleFor(block), forceStrutHeight: true)
      ..text = layout.spanFor(block)
      ..layout(maxWidth: maxWidth ?? max(layout.characterWidth, layout.width - layout.inset(block)));
  }

  void _placeMeasuredText(HtmlContent block, double gap) {
    if (block.tag.isHeading && _painter.height <= layout.height) gap = _makeRoom(_painter.height, gap);
    // 同栏连续附言共用一块底纹，只在首段预留上下内边距。
    final padding = block.tag == HtmlContentType.afterword ? layout.afterwordPadding * 2 : 0.0;
    var extra = _pages.last.lastOrNull?.tag == block.tag ? 0.0 : padding;
    if (gap + extra + _painter.height <= _remaining) {
      _remaining -= extra;
      _append(block.copyWith(size: Size(_painter.maxIntrinsicWidth, _painter.height), paddingTop: gap));
      return;
    }

    final lines = _painter.computeLineMetrics();
    final brackets = block.rubyBrackets;
    var start = 0;
    var line = 0;
    while (line < lines.length) {
      gap = _makeRoom(lines[line].height + extra, gap);
      if (_pages.last.isEmpty) extra = padding;
      _remaining -= extra;
      extra = 0;
      var used = 0.0;
      do {
        used += lines[line++].height;
      } while (line < lines.length && gap + used + lines[line].height <= _remaining);

      var end = block.content.length;
      if (line < lines.length) {
        // 从下一行内部查询行首，保留换行处的空格和原文 UTF-16 偏移。
        final next = lines[line];
        final pos = _painter.getPositionForOffset(Offset(next.left + next.width / 2, next.baseline - next.ascent / 2));
        final boundary = _painter.getLineBoundary(pos).start - block.indent.length;
        end = brackets.sourceOffset(boundary);
      }
      _append(
        block.copyWith(
          content: block.content.substring(start, end),
          offset: block.offset + start,
          isContinuation: block.isContinuation || start > 0,
          size: Size(_painter.maxIntrinsicWidth, used),
          paddingTop: gap,
        ),
      );
      start = end;
      gap = 0;
    }
  }

  // 紧随图片的 figcaption 复用预量结果，并由本次排版一并消费。
  int _placeBlock(int index, double gap) {
    final block = blocks[index];
    var size = Size(layout.width, 26);
    if (block.media case final clip?) {
      size = Size(layout.width, clip.video ? min(layout.width * 9 / 16, layout.height * .6) : 56);
    }
    final next = blocks.elementAtOrNull(index + 1);
    final caption = block.isImage && next?.tag == HtmlContentType.caption ? next : null;
    final title = block.imageTitle;
    var reserve = 0.0;
    if (block.isImage) {
      if (caption != null || title != null) {
        final label = caption ?? HtmlContent(tag: HtmlContentType.caption, content: title!);
        _measure(label);
        reserve = min(layout.captionSpace, (_painter.height + layout.captionGap).ceilToDouble());
      }
      final limit = block.tag == HtmlContentType.portrait ? layout.height * .39 : layout.height - reserve;
      size = block.size * min(1.0, min(layout.width / block.size.width, limit / block.size.height));
    }
    if (gap + size.height + reserve > _remaining && _pages.last.isNotEmpty) {
      final available = _remaining - gap - reserve;
      if (reserve > 0 && available >= size.height * .75) {
        size = size * (available / size.height);
      } else {
        gap = _makeRoom(size.height + reserve, gap);
      }
    }
    _append(block.copyWith(size: size, paddingTop: gap));
    if (caption != null) {
      _placeMeasuredText(caption, layout.captionGap);
      return 2;
    }
    _remaining -= reserve;
    return 1;
  }

  void _placeTags(HtmlContent block, double gap) {
    // 仅在完整标签之间拆行，保留原段落坐标供选中和划线使用。
    var first = 0;
    var used = 0.0;
    var tallest = 0.0;
    void finishRow(int next) {
      final row = block.runs.sublist(first, next);
      final start = row.first.start;
      gap = _makeRoom(tallest, gap);
      _append(
        block.copyWith(
          runs: row,
          content: block.content.substring(start - block.offset, row.last.end - block.offset),
          offset: start,
          size: Size(used, tallest),
          paddingTop: gap,
        ),
      );
      first = next;
      gap = layout.tagPadding.vertical;
      used = tallest = 0;
    }

    for (final (index, run) in block.runs.indexed) {
      final label = block.content.substring(run.start - block.offset, run.end - block.offset);
      _painter
        ..strutStyle = StrutStyle.fromTextStyle(layout.caption, forceStrutHeight: true)
        ..text = TextSpan(text: label, style: layout.caption)
        ..layout(maxWidth: layout.width - layout.tagPadding.horizontal);
      final chipWidth = _painter.width + layout.tagPadding.horizontal;
      if (used > 0 && used + layout.tagGap + chipWidth > layout.width) {
        finishRow(index);
      }
      used += (used > 0 ? layout.tagGap : 0) + chipWidth;
      tallest = max(tallest, _painter.height + layout.tagPadding.vertical);
    }
    finishRow(block.runs.length);
  }

  Future<List<double>?> _measureColumns(int first, HtmlTableRow row) async {
    final padding = layout.cellPadding(row.columns).horizontal;
    final minimum = layout.characterWidth * 1.8 + padding;
    if (minimum > layout.width / row.columns) return const [];

    final widths = List.filled(row.columns, minimum);
    for (var j = 0; j < row.total * row.columns; j++) {
      if (_budget.elapsedMilliseconds >= 6 && await _yieldAndCheckCancellation()) return null;
      _measure(blocks[first + j], double.infinity);
      final col = j % row.columns;
      widths[col] = max(widths[col], _painter.maxIntrinsicWidth.ceilToDouble() + padding);
    }
    // 先满足短列的自然宽度，余下的空间由需要折行的列等分。
    var remaining = layout.width;
    final order = List.generate(widths.length, (i) => i)..sort((a, b) => widths[a].compareTo(widths[b]));
    final extra = max(0.0, (layout.width - widths.reduce((a, b) => a + b)) / widths.length);
    for (final (i, col) in order.indexed) {
      widths[col] = min(widths[col] + extra, remaining / (order.length - i));
      remaining -= widths[col];
    }
    return widths;
  }

  double _rowHeight(int first) {
    final padding = layout.cellPadding(_widths.length);
    var tallest = 0.0;
    for (final (col, w) in _widths.indexed) {
      _measure(blocks[first + col], w - padding.horizontal);
      tallest = max(tallest, _painter.height);
    }
    return tallest.ceilToDouble() + padding.vertical;
  }

  // 栏宽不足或行高超过整页时，交给普通段落逻辑逐格分页。
  bool _placeRow(int i, HtmlTableRow row, double gap) {
    if (_widths.isEmpty) return false;
    final h = _rowHeight(i);
    if (h > layout.height) return false;
    if (row.index > 0) gap = 0;
    var reserve = h;
    if (row.header && row.index + 1 < row.total) {
      final next = _rowHeight(i + row.columns);
      if (h + next <= layout.height) reserve += next;
    }
    gap = _makeRoom(reserve, gap);
    for (final (col, w) in _widths.indexed) {
      _pages.last.add(blocks[i + col].copyWith(size: Size(w, h), paddingTop: col == 0 ? gap : 0));
    }
    _remaining -= gap + h;
    return true;
  }
}
