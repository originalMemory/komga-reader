import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:archive/archive.dart';
import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:komga_reader/common/file_utils.dart';
import 'package:komga_reader/common/helper/offline_index.dart';
import 'package:komga_reader/common/model/epub_manifest.dart';
import 'package:xml/xml_events.dart';
import 'package:komga_reader/read/models/html_content.dart';

part 'epub_chapter_parser.dart';
part 'epub_glossary.dart';
part 'epub_companion.dart';
part 'epub_index.dart';

class EpubHtmlExtractor {
  final Archive _archive;
  final imageKey = Object();
  final _pendingGlossaries = <String>{};
  ({String path, Map<String, String> notes})? _noteFile;

  EpubHtmlExtractor(this._archive);

  void registerGlossary(Uri base, String href) {
    final uri = Uri.tryParse(href);
    if (uri == null || uri.hasScheme || uri.hasAuthority) return;
    _pendingGlossaries.add(base.resolveUri(uri).pathSegments.join('/'));
  }

  Uint8List readResource(String path) {
    final file = _archive.findFile(path);
    if (file == null || !file.isFile) throw FormatException('EPUB 资源不存在: $path');
    // 直接读取 ZIP 条目，避免 ArchiveFile.content 保留整本书的解压副本。
    return file.rawContent!.readBytes();
  }

  // 同一次阅读只解压一次，WebView 的分段请求和 Flutter 播放器共用文件。
  Directory? _mediaDir;
  Directory get temporaryDirectory => _mediaDir ??= Directory.systemTemp.createTempSync('komga-reader-');
  final _mediaFiles = <String, File>{};
  final _players = <Future<void> Function()>{};

  // 翻页销毁控件和关闭窗口都会释放播放器，删除文件前等待同一次释放完成。
  Future<void> Function() registerPlayer(Future<void> Function() dispose) {
    Future<void>? pending;
    Future<void> release() => pending ??= dispose().whenComplete(() => _players.remove(release));
    _players.add(release);
    return release;
  }

  File mediaFile(String path) => _mediaFiles.putIfAbsent(path, () {
    final dir = temporaryDirectory;
    final file = File('${dir.path}/${_mediaFiles.length}');
    final output = OutputFileStream(file.path);
    try {
      _archive.findFile(path)!.writeContent(output);
    } finally {
      output.closeSync();
    }
    return file;
  });

  Future<void> close() async {
    await Future.wait(_players.map((release) => release()));
    await _mediaDir?.delete(recursive: true);
  }

  EpubClip _clip(Element node, Uri base) {
    String? local(String? src) {
      if (src == null || src.trim().isEmpty) return null;
      final uri = Uri.tryParse(src.trim());
      if (uri == null || uri.hasScheme || uri.hasAuthority) return null;
      final path = base.resolveUri(uri).pathSegments.join('/');
      return _archive.findFile(path)?.isFile == true ? path : null;
    }

    final sources = [node.attributes['src'], for (final src in node.querySelectorAll('source')) src.attributes['src']];
    return (
      path: sources.map(local).nonNulls.firstOrNull ?? '',
      poster: local(node.attributes['poster']),
      video: node.localName == 'video',
      title: node.attributes['title'] ?? node.attributes['aria-label'] ?? '',
    );
  }

  String? noteText(String path, String anchor) {
    if (_noteFile?.path != path) {
      _noteFile = (path: path, notes: _extractNotes(utf8.decode(readResource(path))));
    }
    return _noteFile!.notes[anchor];
  }

  static const _blocks = {
    'body',
    'details',
    'summary',
    'p',
    'div',
    'section',
    'article',
    'aside',
    'header',
    'footer',
    'ol',
    'ul',
    'li',
    'blockquote',
    'pre',
    'figure',
    'figcaption',
    'table',
    'caption',
    'tr',
    'td',
    'th',
    'dt',
    'dd',
    'br',
    'hr',
  };
  static final _whitespace = RegExp(r'\s+');

  static bool _semantic(Element element, String type) =>
      element.attributes['epub:type']?.split(' ').contains(type) == true || element.attributes['role'] == 'doc-$type';

  static bool _isNote(Element node) => _semantic(node, 'footnote') || _semantic(node, 'endnote');

  static final _displayNone = RegExp(
    r'(?:^|;)\s*display\s*:\s*none\s*(?:!\s*important\s*)?(?:;|$)',
    caseSensitive: false,
  );

  static final _hasImage = RegExp(r'<(?:img|image)\b', caseSensitive: false);

  static Document _parse(String html, {Map<String, String>? notes, bool indexImages = false}) {
    final doc = html_parser.parse(html);
    if (indexImages && _hasImage.hasMatch(html)) {
      // 与网页端一样，先按文档顺序编号，再排除隐藏内容和媒体备用图。
      for (final (i, node) in doc.body!.querySelectorAll('img, image').indexed) {
        node.attributes['data-reader-image'] = 'reader:image:$i';
      }
    }
    for (final node in doc.querySelectorAll('[hidden], [style]').reversed) {
      if (!node.attributes.containsKey('hidden') && !_displayNone.hasMatch(node.attributes['style']!)) continue;
      // 先处理内层隐藏节点，保留被容器整体隐藏的脚注和尾注。
      if (notes != null) {
        for (final target in [node, ...node.querySelectorAll('[id]')]) {
          if (target.id.isNotEmpty && _isNote(target)) {
            notes[target.id] = _noteText(target);
          }
        }
      }
      if (node.localName == 'body') {
        node.nodes.clear();
      } else {
        node.remove();
      }
    }
    return doc;
  }

  static Iterable<(Node, bool)> _rubyParts(Element ruby) sync* {
    var afterRp = false;
    for (final child in ruby.nodes) {
      final tag = child is Element ? child.localName : null;
      yield (child, tag == 'rt' && !afterRp);
      if (child is Element || child is Text && child.text.trim().isNotEmpty) afterRp = tag == 'rp';
    }
  }

  static final imagePath = RegExp(r'\.(png|jpe?g|gif|webp|bmp|avif)$', caseSensitive: false);

  static String? _imageSource(Element node) {
    if (node.localName == 'image') {
      final href =
          node.attributes['href'] ??
          node.attributes.entries.where((a) => a.key.toString() == 'xlink:href').firstOrNull?.value;
      if (href == null || href.startsWith('#') || href.toLowerCase().endsWith('.svg')) return null;
      return href.trim();
    }
    return const [
      'src',
      'data-src',
      'data-original',
      'data-lazy-src',
    ].map((key) => node.attributes[key]?.trim()).firstWhere((s) => s != null && s.isNotEmpty, orElse: () => null);
  }

  static String _noteText(Element node, {bool baseOnly = false}) {
    final text = StringBuffer();
    var breaks = 0;
    void visit(Node child) {
      if (child is Text) {
        final value = child.text.replaceAll(_whitespace, ' ');
        if (value.trim().isEmpty && breaks > 0) return;
        if (breaks > 0 && text.isNotEmpty) text.write('\n' * breaks);
        text.write(breaks > 0 ? value.trimLeft() : value);
        breaks = 0;
        return;
      }
      if (child is! Element || _semantic(child, 'backlink')) return;
      if (child.localName == 'ruby') {
        for (final (part, bare) in _rubyParts(child)) {
          if (baseOnly && part is Element && (part.localName == 'rp' || part.localName == 'rt')) continue;
          visit(bare ? Text('（${part.text}）') : part);
        }
        return;
      }
      if (child.localName == 'br') {
        breaks++;
        return;
      }
      final block = _blocks.contains(child.localName);
      if (block && breaks == 0) breaks = 1;
      child.nodes.forEach(visit);
      if (block && breaks == 0) breaks = 1;
    }

    visit(node);
    return text.toString().trim();
  }

  static Map<String, String> _extractNotes(String html) {
    final notes = <String, String>{};
    final body = _parse(html, notes: notes).body!;
    notes[''] = _noteText(body);
    for (final node in body.querySelectorAll('[id], a[name]')) {
      var target = node;
      if (node.localName == 'a' || node.nodes.isEmpty) {
        while (!_blocks.contains(target.localName) && target.parent != null) {
          target = target.parent!;
        }
      }
      final text = _noteText(target);
      if (node.id.isNotEmpty) notes[node.id] = text;
      if (node.attributes['name'] case final name?) notes[name] = text;
    }
    return notes;
  }

  static String _searchText(Element body, List<(int, String)> readings) {
    final text = StringBuffer();
    void visit(Node node) {
      if (node is Text) {
        text.write(node.text);
        return;
      }
      if (node is! Element) return;
      final tag = node.localName;
      if (tag == 'script' || tag == 'style' || tag == 'title') return;
      if (tag == 'rt' || tag == 'rp') {
        readings.add((text.length, node.text));
        return;
      }
      if (tag == 'img' || tag == 'image' || tag == 'audio' || tag == 'video') {
        if (tag != 'image' || _imageSource(node) != null) text.write('\uFFFC');
        return;
      }
      final block = _blocks.contains(tag) || _ChapterParser._headings.containsKey(tag);
      if (block) text.write(' ');
      node.nodes.forEach(visit);
      if (block) text.write(' ');
    }

    visit(body);
    return text.toString();
  }

  Future<ChapterContent> extractContent(String path) async {
    final notes = <String, String>{};
    final body = _parse(utf8.decode(readResource(path)), notes: notes, indexImages: true).body!;
    final base = Uri(path: '/$path');
    final images = <Element, HtmlContent>{};
    for (final node in body.querySelectorAll('audio img, video img, audio image, video image')) {
      node.remove();
    }
    for (final node in body.querySelectorAll('img, image')) {
      final source = _imageSource(node);
      if (source == null) continue;
      final image = await _processImage(base, source);
      if (image != null) images[node] = image;
    }
    return _ChapterParser(this, base, images, notes).parse(body);
  }

  Future<HtmlContent?> _processImage(Uri base, String source) async {
    try {
      final uri = base.resolve(source);
      final Uint8List bytes;
      if (uri.scheme == 'data') {
        bytes = uri.data!.contentAsBytes();
      } else if (uri.scheme == 'http' || uri.scheme == 'https') {
        final data = await FileUtils.downloadToBytes(uri.toString());
        if (data == null) return null;
        bytes = Uint8List.fromList(data);
      } else if (!uri.hasScheme && !uri.hasAuthority) {
        bytes = readResource(uri.pathSegments.join('/'));
      } else {
        return null;
      }
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      ui.ImageDescriptor? descriptor;
      try {
        descriptor = await ui.ImageDescriptor.encoded(buffer);
        return HtmlContent(
          tag: HtmlContentType.img,
          content: uri.toString(),
          imageBytes: bytes,
          size: ui.Size(descriptor.width.toDouble(), descriptor.height.toDouble()),
        );
      } finally {
        descriptor?.dispose();
        buffer.dispose();
      }
    } catch (_) {
      return null;
    }
  }
}
