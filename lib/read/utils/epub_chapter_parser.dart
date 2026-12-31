part of 'epub_html_extractor.dart';

typedef _Markup = ({Set<InlineStyle> styles, BookLink? link, bool glossary, bool titlePage});

/// 解析状态只属于本章，前后章可以独立预加载。
class _ChapterParser {
  static const _complexCell =
      'table, img, svg, audio, video, details, ol, ul, pre, hr, [rowspan]:not([rowspan="1"]), [colspan]:not([colspan="1"])';
  static final _headings = {for (final tag in HtmlContentType.values) if (tag.isHeading) tag.name: tag};
  // “第一部手机”等普通标题不拆分，部、篇等量词后需有分隔符。
  static final _number = RegExp(r'^第\s*[0-9０-９〇零一二三四五六七八九十百千万两廿卅]+\s*(?:[卷章节回话幕]|[部篇](?=[\s:：·—]))');

  final EpubHtmlExtractor book;
  final Uri base;
  final Map<Element, HtmlContent> images;
  final Map<String, String> notes;
  final blocks = <HtmlContent>[];
  final anchors = <String, int>{};
  final text = StringBuffer();
  // 用正文 UTF-16 偏移记录锚点、行内样式和书签，段间分隔符占一位。
  var offset = 0;
  int? numberLength;
  List<InlineRun>? runs;
  String? marker;
  var breaks = 0;
  var listDepth = 0;
  var space = false;
  var cellBreak = false;

  _ChapterParser(this.book, this.base, this.images, this.notes);

  ChapterContent parse(Element body) {
    _visit(body, HtmlContentType.text, const (styles: <InlineStyle>{}, link: null, glossary: false, titlePage: false));
    return (blocks: blocks, anchors: anchors, notes: notes);
  }

  void _add(HtmlContent block) {
    blocks.add(block);
    offset += block.bookmarkText.length + 1;
  }

  void _flush(HtmlContentType type, {HtmlTableRow? row}) {
    space = cellBreak = false;
    if (text.isEmpty && !type.isCell) return;
    final content = text.toString();
    final number = type.isHeading ? numberLength ?? _number.firstMatch(content)?.end : null;
    _add(
      HtmlContent(
        tag: type,
        content: content,
        headingNumberEnd: number != null && number < content.length ? offset + number : 0,
        offset: offset,
        runs: runs ?? const [],
        row: row,
        marker: marker,
        listDepth: listDepth,
        lineBreaks: breaks,
      ),
    );
    text.clear();
    numberLength = null;
    marker = null;
    runs = null;
    breaks = 0;
  }

  void _appendText(String input, HtmlContentType type, Set<InlineStyle> styles, BookLink? link) {
    final pre = type == HtmlContentType.pre;
    final raw = pre ? input : input.replaceAll(EpubHtmlExtractor._whitespace, ' ');
    final value = pre ? raw : raw.trim();
    if (value.isNotEmpty) {
      if (cellBreak) {
        text.write('\n');
        cellBreak = false;
      } else if (!pre && text.isNotEmpty && (space || raw.startsWith(' '))) {
        text.write(' ');
      }
      final start = offset + text.length;
      text.write(value);
      if (styles.isNotEmpty || link != null) {
        (runs ??= []).add((start: start, end: offset + text.length, styles: styles, link: link));
      }
    }
    if (raw.isNotEmpty) space = raw.endsWith(' ');
  }

  _Markup _inherit(Element node, HtmlContentType type, _Markup parent) {
    final tag = node.localName;
    var (:styles, :link, :glossary, :titlePage) = parent;
    if (tag == 'body' || tag == 'section' || tag == 'dl' || tag == 'article' || tag == 'div') {
      glossary |= EpubHtmlExtractor._semantic(node, 'glossary');
      titlePage |= EpubHtmlExtractor._semantic(node, 'titlepage');
    }
    if (node.attributes['href'] case final String href when tag == 'a') {
      link = (
        href: href.trim(),
        note: EpubHtmlExtractor._semantic(node, 'noteref'),
        glossary: EpubHtmlExtractor._semantic(node, 'glossref'),
      );
      if (link.glossary) book.registerGlossary(base, link.href);
    }
    final style = switch (tag) {
      'a' when EpubHtmlExtractor._semantic(node, 'backlink') => InlineStyle.backlink,
      'rp' || 'rt' => InlineStyle.ruby,
      'b' || 'strong' => InlineStyle.bold,
      'i' || 'em' => InlineStyle.italic,
      'sup' => InlineStyle.superscript,
      'sub' => InlineStyle.subscript,
      'u' => InlineStyle.underline,
      's' || 'del' => InlineStyle.strike,
      'ins' => InlineStyle.insert,
      'mark' => InlineStyle.mark,
      'small' => InlineStyle.small,
      'code' when type != HtmlContentType.pre => InlineStyle.code,
      _ => null,
    };
    if (style == null && link == parent.link && glossary == parent.glossary && titlePage == parent.titlePage) {
      return parent;
    }
    return (styles: style == null ? styles : {...styles, style}, link: link, glossary: glossary, titlePage: titlePage);
  }

  void _visit(Node node, HtmlContentType type, _Markup parent, {bool bareRuby = false}) {
    if (node is Text) {
      _appendText(node.text, type, parent.styles, parent.link);
      return;
    }
    if (node is! Element) return;
    final tag = node.localName;
    if (tag == 'script' || tag == 'style' || tag == 'title') return;
    final scope = _inherit(node, type, parent);
    final inCell = type.isCell;
    if (tag == 'br' && (type == HtmlContentType.pre || inCell)) {
      space = cellBreak = false;
      text.write('\n');
      return;
    }
    final heading = _headings[tag];
    final isMedia = tag == 'audio' || tag == 'video';
    final isImage = tag == 'img' || tag == 'image';
    // 仅在边界两侧都有文字时插入换行，嵌套 div / p 共用同一个边界。
    final cellBlock = inCell && (tag == 'p' || tag == 'div');
    if (cellBlock && text.isNotEmpty) cellBreak = true;
    final note = EpubHtmlExtractor._isNote(node);
    final boundary = !inCell && (isImage || isMedia || note || heading != null || EpubHtmlExtractor._blocks.contains(tag));
    if (boundary) _flush(type);
    if (node.id.isNotEmpty) {
      anchors[node.id] = offset + text.length;
      if (note) {
        notes[node.id] = EpubHtmlExtractor._noteText(node);
      }
    }
    if (tag == 'a' && node.attributes['name'] != null) anchors[node.attributes['name']!] = offset + text.length;
    if (bareRuby) {
      // 同一个 rt 即使含有多个 span，也只加一对显示括号。
      _appendText(node.text, type, {...scope.styles, InlineStyle.bareRuby}, scope.link);
      return;
    }
    if (tag == 'table' && _visitTable(node, type, scope)) return;
    final titleLine = !inCell && scope.titlePage && tag == 'p' && node.parent?.localName == 'header';
    if (titleLine && node.classes.contains('tags') && _visitTags(node)) return;
    if (isMedia) {
      _add(HtmlContent(tag: HtmlContentType.media, content: '', media: book._clip(node, base), offset: offset));
      return;
    }
    if (isImage) {
      _visitImage(node, scope.link, scope.glossary || scope.titlePage);
      return;
    }
    if (tag == 'hr') {
      _add(HtmlContent(tag: HtmlContentType.rule, content: '', offset: offset));
      return;
    }
    if (tag == 'br') {
      breaks++;
      return;
    }
    final childType = inCell
        ? type
        : switch (tag) {
            _ when note => HtmlContentType.note,
            'aside' => node.classes.contains('afterword') ? HtmlContentType.afterword : HtmlContentType.aside,
            'details' => HtmlContentType.detail,
            'summary' => HtmlContentType.summary,
            'caption' => HtmlContentType.tableCaption,
            'dt' when scope.glossary =>
              node.previousElementSibling?.localName == 'dt' ? HtmlContentType.caption : HtmlContentType.term,
            'dd' when scope.glossary => HtmlContentType.profile,
            'p' when titleLine => HtmlContentType.caption,
            'blockquote' => HtmlContentType.quote,
            'figcaption' => HtmlContentType.caption,
            'li' => HtmlContentType.item,
            'pre' => HtmlContentType.pre,
            _ => heading ?? type,
          };
    final number = type.isHeading && text.isEmpty && tag == 'span' && node.classes.contains('number');
    if (tag == 'ol' || tag == 'ul') {
      _visitList(node, childType, scope);
    } else if (tag == 'ruby') {
      for (final (child, bare) in EpubHtmlExtractor._rubyParts(node)) {
        _visit(child, childType, scope, bareRuby: bare);
      }
    } else {
      for (final child in node.nodes) {
        _visit(child, childType, scope);
      }
    }
    if (number && text.isNotEmpty) numberLength = text.length;
    if (cellBlock && text.isNotEmpty) cellBreak = true;
    if (boundary) {
      _flush(childType);
      breaks = 0;
    }
  }

  void _visitList(Element node, HtmlContentType type, _Markup scope) {
    listDepth++;
    var number = int.tryParse(node.attributes['start'] ?? '') ?? 1;
    for (final child in node.children) {
      if (child.localName == 'li') {
        number = int.tryParse(child.attributes['value'] ?? '') ?? number;
        marker = node.localName == 'ol' ? '${number++}.' : (listDepth.isOdd ? '•' : '◦');
      }
      _visit(child, type, scope);
      marker = null;
    }
    listDepth--;
  }

  bool _visitTable(Element node, HtmlContentType type, _Markup scope) {
    final rows = node.querySelectorAll('tr');
    final columns = rows.firstOrNull?.children.length ?? 0;
    if (columns == 0 || rows.any((r) => r.children.length != columns) || node.querySelector(_complexCell) != null) {
      return false;
    }
    final caption = node.querySelector('caption');
    if (caption != null) _visit(caption, type, scope);
    for (final (i, row) in rows.indexed) {
      final group = row.parent!;
      if (group.id.isNotEmpty) anchors.putIfAbsent(group.id, () => offset);
      if (row.id.isNotEmpty) anchors[row.id] = offset;
      final header = group.localName == 'thead' || (i == 0 && row.children.every((cell) => cell.localName == 'th'));
      final info = (columns: columns, index: i, total: rows.length, header: header, footer: group.localName == 'tfoot');
      for (final (j, cell) in row.children.indexed) {
        final kind = header || cell.localName == 'th' ? HtmlContentType.headerCell : HtmlContentType.cell;
        _visit(cell, kind, scope);
        _flush(kind, row: j == 0 ? info : null);
      }
    }
    return true;
  }

  bool _visitTags(Element node) {
    final labels = node.children.where((e) => e.localName == 'span' && e.classes.contains('tag'));
    if (labels.isEmpty) return false;
    for (final label in labels) {
      if (text.isNotEmpty) text.write(' · ');
      final start = offset + text.length;
      text.write(label.text.trim());
      (runs ??= []).add((start: start, end: offset + text.length, styles: const {}, link: null));
    }
    _flush(HtmlContentType.tags);
    return true;
  }

  void _visitImage(Element node, BookLink? link, bool portrait) {
    final image = images[node];
    if (image == null) return;
    anchors[node.attributes['data-reader-image']!] = offset;
    var title = node.attributes['title']?.replaceAll(EpubHtmlExtractor._whitespace, ' ').trim();
    if (title != null) {
      var parent = node.parent;
      while (parent != null && parent.localName != 'figure') {
        parent = parent.parent;
      }
      if (title.isEmpty || parent?.querySelector('figcaption')?.text.trim().isNotEmpty == true) title = null;
    }

    // 仅将指向书内图片的链接交给画廊，保留目录、资料卡和外部跳转。
    String? originalPath;
    if (link != null) {
      final href = Uri.tryParse(link.href);
      if (href != null && !href.hasScheme && !href.hasAuthority && EpubHtmlExtractor.imagePath.hasMatch(href.path)) {
        final target = base.resolveUri(href);
        if (target.toString() != image.content) originalPath = target.pathSegments.join('/');
        link = null;
      }
    }
    _add(
      image.copyWith(
        tag: portrait ? HtmlContentType.portrait : image.tag,
        offset: offset,
        imageLink: link,
        originalImagePath: originalPath,
        imageTitle: title,
      ),
    );
  }
}
