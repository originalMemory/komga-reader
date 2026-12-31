import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:komga_reader/common/model/epub_manifest.dart';
import 'package:xml/xml.dart';

EpubManifest localManifest(Archive archive, String filename, DateTime modified) {
  XmlDocument read(String path) {
    final file = archive.findFile(path);
    if (file == null || !file.isFile) throw FormatException('缺少 EPUB 资源 $path');
    return XmlDocument.parse(utf8.decode(file.rawContent!.readBytes()));
  }

  final opf = read('META-INF/container.xml').findAllElements('rootfile').first.getAttribute('full-path')!;
  final package = read(opf);
  final base = Uri(path: '/$opf');
  final items = <String, EpubLink>{};
  final fallbacks = <String, String>{};
  EpubLink? nav;
  for (final item in package.findAllElements('item')) {
    final uri = base.resolve(item.getAttribute('href')!);
    if (uri.hasScheme || uri.hasAuthority) continue;
    final link = EpubLink(href: uri.path.substring(1), type: item.getAttribute('media-type')!);
    final id = item.getAttribute('id')!;
    items[id] = link;
    if (item.getAttribute('fallback') case final fallback?) fallbacks[id] = fallback;
    if (item.getAttribute('properties')?.split(' ').contains('nav') == true) nav = link;
  }
  final spine = package.findAllElements('spine').first;
  final order = <EpubLink>[];
  for (final ref in spine.findElements('itemref')) {
    if (ref.getAttribute('linear') == 'no') continue;
    var id = ref.getAttribute('idref');
    final visited = <String>{};
    while (id != null && visited.add(id)) {
      final link = items[id];
      if (link != null && (link.type == 'application/xhtml+xml' || link.type == 'text/html') &&
          archive.findFile(link.resourcePath)?.isFile == true) {
        order.add(link);
        break;
      }
      id = fallbacks[id];
    }
  }
  if (order.isEmpty) throw const FormatException('没有可读章节');
  final ncx = items[spine.getAttribute('toc')];
  var toc = <EpubTocItem>[];
  for (final source in [nav, ncx].nonNulls) {
    try {
      final xml = read(source.resourcePath);
      final modern = source == nav;
      final root = modern
          ? xml.findAllElements('nav').firstWhere((node) => node.getAttribute('epub:type')?.split(' ').contains('toc') == true)
          : xml.findAllElements('navMap').first;
      final paths = order.map((link) => link.href).toSet();
      final directory = Uri.parse('/${source.href}');
      List<EpubTocItem> entries(XmlElement parent) {
        final result = <EpubTocItem>[];
        final list = modern ? parent.getElement('ol') : parent;
        if (list == null) return result;
        for (final node in list.findElements(modern ? 'li' : 'navPoint')) {
          final label = modern ? node.getElement('a') ?? node.getElement('span') : node.getElement('navLabel');
          final target = modern ? label?.getAttribute('href') : node.getElement('content')?.getAttribute('src');
          final uri = target == null ? null : directory.resolve(target);
          final children = entries(node);
          final valid = uri != null && !uri.hasScheme && !uri.hasAuthority && paths.contains(uri.path.substring(1));
          if (!valid && children.isEmpty) continue;
          result.add(EpubTocItem(title: label?.innerText.trim() ?? '', href: valid ? uri.toString().substring(1) : '', children: children));
        }
        return result;
      }

      toc = entries(root);
      if (toc.isNotEmpty) break;
    } on Exception {
      // 目录缺失或损坏时仍可按 spine 阅读。
    } on StateError {
      continue;
    }
  }
  final title = package.findAllElements('title', namespace: '*').firstOrNull?.innerText.trim();
  return EpubManifest(
    context: '',
    metadata: EpubMetadata(title: title == null || title.isEmpty ? filename : title, conformsTo: '', modified: modified),
    readingOrder: order,
    resources: items.values.toList(),
    toc: toc.isNotEmpty ? toc : [for (final link in order) EpubTocItem(title: link.resourcePath.split('/').last, href: link.href)],
    links: const [],
    images: const [],
    landmarks: const [],
    pageList: const [],
  );
}
