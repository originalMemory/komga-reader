part of 'epub_html_extractor.dart';

Element? _ancestor(Element node, String tag) {
  for (var parent = node.parent; parent != null; parent = parent.parent) {
    if (parent.localName == tag) return parent;
  }
  return null;
}

bool _inGlossary(Element node) {
  for (Element? current = node; current != null; current = current.parent) {
    if (EpubHtmlExtractor._semantic(current, 'glossary')) return true;
  }
  return false;
}

typedef EpubCompanion = ({List<GlossaryEntry> entries, List<EpubIllustration> images});

class EpubIllustration {
  final int? chapter;
  final String document;
  final String title;
  final String anchor;
  final String caption;
  final String? path;
  final String? original;
  final bool _marked;
  final bool _inDefinition;
  late final bool glossary;
  final bool wide;

  EpubIllustration(
    this.chapter,
    this.document,
    this.title,
    this.anchor,
    this.caption,
    this.path,
    this.original,
    this._marked,
    this._inDefinition,
    this.wide,
  );

  Map<String, dynamic> toJson() => {
    'chapter': chapter,
    'document': document,
    'title': title,
    'anchor': anchor,
    'caption': caption,
    'path': path,
    'original': original,
    'glossary': glossary,
    'wide': wide,
  };

  factory EpubIllustration.fromJson(Map data) => EpubIllustration(
    data['chapter'],
    data['document'],
    data['title'],
    data['anchor'],
    data['caption'],
    data['path'],
    data['original'],
    false,
    false,
    data['wide'],
  )..glossary = data['glossary'];

  (int?, String, bool) get group => (chapter, document, glossary);

  Uint8List readInline(EpubHtmlExtractor book) {
    // 内嵌图只保留出现位置，避免整个索引常驻 Base64。
    final doc = EpubHtmlExtractor._parse(utf8.decode(book.readResource(document)), indexImages: true);
    final node = doc.querySelector('[data-reader-image="$anchor"]')!;
    return Uri.parse(EpubHtmlExtractor._imageSource(node)!).data!.contentAsBytes();
  }
}

extension CompanionIndex on EpubGlossary {
  EpubCompanion _collect(EpubManifest manifest, void Function(int, Element?) onChapter) {
    final images = <EpubIllustration>[];
    final paths = manifest.readingOrder.map((link) => link.resourcePath).toList();
    void scan(String path, int? chapter) {
      final String html;
      try {
        html = utf8.decode(_book.readResource(path));
      } on FormatException {
        if (chapter != null) onChapter(chapter, null);
        return;
      }
      final doc = EpubHtmlExtractor._parse(html, indexImages: true);
      final body = doc.body!;
      if (chapter != null) onChapter(chapter, body);
      if (!EpubHtmlExtractor._hasImage.hasMatch(html) && !html.contains('gloss')) return;
      final base = Uri(path: '/$path');
      for (final a in body.querySelectorAll('a[href]')) {
        if (EpubHtmlExtractor._semantic(a, 'glossref')) _book.registerGlossary(base, a.attributes['href']!);
      }
      final marked = body.querySelectorAll('dl').any(_inGlossary);
      final heading = chapter == null ? '' : manifest.chapterTitle(chapter);
      final title = heading.isNotEmpty ? heading : body.querySelector('h1,h2,h3')?.text.trim() ?? path.split('/').last;
      for (final node in body.querySelectorAll('img, image')) {
        if (_ancestor(node, 'audio') != null || _ancestor(node, 'video') != null) continue;
        final src = EpubHtmlExtractor._imageSource(node);
        if (src == null) continue;
        if (src.startsWith('data:image/svg')) continue;
        final inline = src.startsWith('data:image/');
        final resource = inline ? null : _localImage(base, src);
        if (!inline && resource == null) continue;
        final link = _ancestor(node, 'a')?.attributes['href'];
        final caption =
            _ancestor(node, 'figure')?.querySelector('figcaption')?.text.trim() ??
            node.attributes['title'] ??
            node.attributes['alt'] ??
            '';
        final width = double.tryParse(node.attributes['width'] ?? '');
        final height = double.tryParse(node.attributes['height'] ?? '');
        final image = EpubIllustration(
          chapter,
          path,
          title,
          node.attributes['data-reader-image']!,
          caption,
          resource,
          link == null ? null : _localImage(base, link),
          _inGlossary(node) || chapter == null,
          !marked && _ancestor(node, 'dd') != null,
          width != null && height != null && width > height,
        );
        images.add(image);
      }
      // 词条提取会移除说明和媒体节点，先保留插画的原始顺序与图注。
      if (marked || _book._pendingGlossaries.contains(path)) _index(path, doc);
    }

    for (final (chapter, path) in paths.indexed) {
      scan(path, chapter);
    }
    _indexPending();
    final documents = _entries.map((entry) => entry.path).toSet();
    for (final path in documents.difference(paths.toSet())) {
      scan(path, null);
    }
    _indexPending();
    // 普通定义列表也可能由后续章节的 glossref 指定为资料页。
    for (final image in images) {
      image.glossary = image._marked || image._inDefinition && documents.contains(image.document);
    }
    return (entries: _entries, images: images);
  }

  String? _localImage(Uri base, String source) {
    final uri = Uri.tryParse(source);
    if (uri == null || uri.hasScheme || uri.hasAuthority || !EpubHtmlExtractor.imagePath.hasMatch(uri.path)) {
      return null;
    }
    final path = base.resolveUri(uri).pathSegments.join('/');
    return _book._archive.findFile(path) == null ? null : path;
  }
}
