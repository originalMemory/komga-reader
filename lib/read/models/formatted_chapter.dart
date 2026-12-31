import 'dart:math';
import 'dart:ui' show TextRange;

import 'package:collection/collection.dart';
import 'package:komga_reader/common/db/drift_db.dart' show ReadBookmark;
import 'package:komga_reader/read/models/epub_chapter_format_vo.dart' show PageHighlight;
import 'package:komga_reader/read/models/html_content.dart';
import 'package:komga_reader/read/models/read_bookmark_locator.dart';
import 'package:komga_reader/read/utils/chapter_layout.dart';

class FormattedChapter {
  final ChapterContent content;
  List<HtmlContent> get blocks => content.blocks;
  late ChapterLayout layout;
  late List<List<HtmlContent>> _pages;
  late final bookmarkText = _bookmarkText();
  final _ranges = <ReadBookmark, TextRange?>{};

  FormattedChapter(this.content);

  BookmarkText _bookmarkText() {
    final source = StringBuffer();
    for (final (i, block) in blocks.indexed) {
      if (i > 0) source.write(block.tag.isCell && block.row == null ? '\t' : '\n');
      source.write(block.bookmarkText);
    }
    return BookmarkText(source.toString());
  }

  void applyLayout(ChapterLayout layout, List<List<HtmlContent>> pages) {
    this.layout = layout;
    _pages = pages;
  }

  TextRange? rangeOf(ReadBookmark mark, Map<String, dynamic> locator) =>
      _ranges.putIfAbsent(mark, () => bookmarkText.locate(mark.content, locator));

  // 缓存按栏分页，阅读进度、书签和翻页都以一屏为单位。
  int get pageCount => layout.spread ? (_pages.length + 1) ~/ 2 : _pages.length;

  int? rightStart(int page) => layout.spread ? _pages[page * 2].length : null;

  List<HtmlContent> contentsAt(int page) {
    if (!layout.spread) return _pages[page];
    final left = page * 2;
    return left + 1 < _pages.length ? [..._pages[left], ..._pages[left + 1]] : _pages[left];
  }

  int offsetAt(int page) => _pages[layout.spread ? page * 2 : page].firstOrNull?.offset ?? 0;

  int pageAt(int offset) {
    if (offset == 0 || blocks.isEmpty) return 0;
    final column = _pages.lastIndexWhere((page) => page.first.offset <= offset);
    return layout.spread ? column ~/ 2 : column;
  }

  String searchQuery(int start, int end) {
    final raw = bookmarkText.source;
    final query = StringBuffer();
    var cursor = start;
    for (final block in blocks) {
      if (block.offset >= end) break;
      if (block.offset + block.textLength <= start) continue;
      for (final run in block.runs) {
        if (run.start >= end) break;
        if (run.end <= start || !run.styles.contains(InlineStyle.ruby)) continue;
        if (run.start > cursor) query.write(raw.substring(cursor, run.start));
        cursor = run.end;
      }
    }
    if (cursor < end) query.write(raw.substring(cursor, end));
    return query.toString().replaceAll('\uFFFC', '').trim();
  }

  String? highlightCopyText(TextRange range) {
    final brackets = <(int, String)>[];
    for (final block in blocks) {
      if (block.offset >= range.end) break;
      if (block.offset + block.textLength <= range.start) continue;
      brackets.addAll(block.rubyBracketsIn(range.start, range.end));
    }
    return brackets.isEmpty ? null : _insertBrackets(range.textInside(bookmarkText.source), brackets);
  }

  String _insertBrackets(String plain, List<(int, String)> brackets) {
    final copy = StringBuffer();
    var last = 0;
    for (final (pos, glyph) in brackets) {
      copy.write(plain.substring(last, pos));
      copy.write(glyph);
      last = pos;
    }
    return (copy..write(plain.substring(last))).toString();
  }

  // SelectionListener 只累计可选文字的长度。章节坐标另含段落换行和插图，不含首行缩进。
  ({String text, String? copyText, int offset, ReadBookmark? highlight})? selectedText(
    List<HtmlContent> contents,
    List<PageHighlight> highlights,
    int base,
    int extent,
  ) {
    final from = min(base, extent);
    final to = max(base, extent);
    final source = bookmarkText.source;
    int? start, end;
    var cellCount = 0;
    final cellBreaks = <int>{};
    List<(int, String)>? brackets;
    var cursor = 0;
    for (final block in contents) {
      if (block.textLength == 0) continue;
      final first = cursor + block.indent.length;
      final extra = block.rubyBrackets;
      cursor = first + block.content.length + extra.length;
      if (first >= to) break;
      if (cursor <= from) continue;
      start ??= block.offset + extra.sourceOffset(max(0, from - first));
      end = block.offset + extra.sourceOffset(min(to, cursor) - first);
      for (final (i, (at, glyph)) in extra.indexed) {
        if (first + at >= to) break;
        if (first + at >= from) (brackets ??= []).add((block.offset + at - i - start, glyph));
      }
      if (block.tag.isCell) {
        cellCount++;
        for (final line in '\n'.allMatches(block.content)) {
          final pos = block.offset + line.start;
          if (pos >= start && pos < end) cellBreaks.add(pos - start);
        }
      }
    }
    if (start == null || end == null) return null;
    final raw = source.substring(start, end);
    // 跨格复制时只替换格内换行，表格行分隔和书签原文保持不变。
    var copyText = cellCount > 1 && cellBreaks.isNotEmpty
        ? raw.replaceAllMapped('\n', (match) => cellBreaks.contains(match.start) ? ' ' : '\n')
        : null;
    if (brackets != null) copyText = _insertBrackets(copyText ?? raw, brackets);
    final text = raw.trim();
    if (text.isEmpty) return null;
    final offset = start + raw.indexOf(text);
    final highlight = highlights.firstWhereOrNull(
      (item) => item.range.start <= offset && item.range.end >= offset + text.length,
    );
    return (text: raw, copyText: copyText, offset: offset, highlight: highlight?.mark);
  }
}
