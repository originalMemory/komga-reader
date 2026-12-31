part of 'epub_html_extractor.dart';

class GlossaryEntry {
  final String path;
  final String anchor;
  final String section;
  final List<String> names;
  final List<String> searchNames;
  final List<({String path, String caption})> images = [];
  final List<EpubClip> media = [];
  final List<(String, String)> facts = [];
  final List<String> paragraphs = [];
  final Map<String, Uri> related = {};
  final Map<String, String> spoilers = {};

  GlossaryEntry(this.path, this.anchor, this.section, this.names, this.searchNames);

  Map<String, dynamic> toJson() => {
    'path': path,
    'anchor': anchor,
    'section': section,
    'names': names,
    'search': searchNames,
    'images': [
      for (final i in images) [i.path, i.caption],
    ],
    'media': [
      for (final m in media) [m.path, m.poster, m.video, m.title],
    ],
    'facts': [
      for (final (k, v) in facts) [k, v],
    ],
    'paragraphs': paragraphs,
    'related': related.map((k, v) => MapEntry(k, v.toString())),
    'details': spoilers,
  };

  factory GlossaryEntry.fromJson(Map data) =>
      GlossaryEntry(
          data['path'],
          data['anchor'],
          data['section'],
          List<String>.from(data['names']),
          List<String>.from(data['search']),
        )
        ..images.addAll([for (final i in data['images']) (path: i[0] as String, caption: i[1] as String)])
        ..media.addAll([
          for (final m in data['media'])
            (path: m[0] as String, poster: m[1] as String?, video: m[2] as bool, title: m[3] as String),
        ])
        ..facts.addAll([for (final f in data['facts']) (f[0] as String, f[1] as String)])
        ..paragraphs.addAll(List<String>.from(data['paragraphs']))
        ..related.addAll({for (final e in (data['related'] as Map).entries) e.key as String: Uri.parse(e.value)})
        ..spoilers.addAll(Map<String, String>.from(data['details']));
}

/// 只索引资料文档。普通阅读不扫描正文，图片在打开卡片时读取。
class EpubGlossary {
  final EpubHtmlExtractor _book;
  final _indexed = <String>{};
  final _entries = <GlossaryEntry>[];
  final _targets = <(String, String), GlossaryEntry>{};
  final _names = <String, GlossaryEntry>{};
  final ({int chapter, String anchor})? body;

  EpubGlossary(this._book, EpubManifest manifest) : body = _discover(_book, manifest);

  Map<String, dynamic> _export() {
    final all = {..._entries, ..._targets.values}.toList();
    final ids = {for (final (i, e) in all.indexed) e: i};
    return {
      'entries': all,
      'listed': _entries.length,
      'targets': [
        for (final e in _targets.entries) [e.key.$2, ids[e.value]],
      ],
    };
  }

  EpubGlossary._restore(this._book, this.body, Map data) {
    final all = [for (final item in data['entries']) GlossaryEntry.fromJson(item)];
    _entries.addAll(all.take(data['listed']));
    for (final entry in all) {
      _indexed.add(entry.path);
      for (final name in entry.searchNames) {
        _names.putIfAbsent(_key(name), () => entry);
      }
    }
    for (final target in data['targets']) {
      final entry = all[target[1]];
      _targets[(entry.path, target[0])] = entry;
    }
  }

  static String _key(String text) => text.trim().replaceAll(EpubHtmlExtractor._whitespace, ' ').toLowerCase();

  void _indexPending() {
    for (final path in _book._pendingGlossaries) {
      _index(path);
    }
    _book._pendingGlossaries.clear();
  }

  GlossaryEntry? lookup(String text) {
    _indexPending();
    return _names[_key(text)];
  }

  GlossaryEntry? resolve(String path, String id) {
    _index(path);
    return _targets[(path, id)];
  }

  static ({int chapter, String anchor})? _discover(EpubHtmlExtractor book, EpubManifest manifest) {
    Uri? body;
    for (final link in manifest.landmarks) {
      if (link.rel == 'bodymatter') body = Uri.tryParse(link.getHrefWithoutResource());
      if (link.rel == 'glossary') book._pendingGlossaries.add(link.resourcePath);
    }
    // 非线性资料页可能不在 Komga 的阅读顺序内，按 OPF 找到标准导航文档。
    Iterable<XmlStartElementEvent> elements(String path, String name) {
      final xml = utf8.decode(book.readResource(path));
      return parseEvents(xml).whereType<XmlStartElementEvent>().where((e) => e.localName == name);
    }

    String? attr(XmlStartElementEvent e, String key) => e.attributes.where((a) => a.name == key).firstOrNull?.value;
    try {
      final root = elements('META-INF/container.xml', 'rootfile').firstOrNull;
      final opf = root == null ? null : attr(root, 'full-path');
      if (opf != null) {
        for (final item in elements(opf, 'item')) {
          if (attr(item, 'properties')?.split(' ').contains('nav') != true) continue;
          final nav = Uri(path: '/$opf').resolve(attr(item, 'href') ?? '');
          for (final a in elements(nav.pathSegments.join('/'), 'a')) {
            final href = attr(a, 'href');
            final types = attr(a, 'epub:type')?.split(' ');
            if (href == null || types == null) continue;
            if (types.contains('bodymatter')) body ??= nav.resolve(href);
            if (types.contains('glossary')) book.registerGlossary(nav, href);
          }
          break;
        }
      }
    } on FormatException {
      // 缺失导航时仍可从正文引用进入词条。
    }
    if (body == null) return null;
    final path = body.pathSegments.join('/');
    final chapter = manifest.readingOrder.indexWhere((link) => link.resourcePath == path);
    return chapter < 0 ? null : (chapter: chapter, anchor: Uri.decodeComponent(body.fragment));
  }

  void _index(String path, [Document? document]) {
    if (!_indexed.add(path)) return;
    if (!RegExp(r'\.x?html?$', caseSensitive: false).hasMatch(path)) return;
    final Document doc;
    try {
      doc = document ?? EpubHtmlExtractor._parse(utf8.decode(_book.readResource(path)));
    } on FormatException {
      return;
    }
    final base = Uri(path: '/$path');
    final heading = doc.querySelector('h1,h2,h3') ?? doc.querySelector('title');
    final section = heading == null ? '' : EpubHtmlExtractor._noteText(heading);
    final lists = doc.querySelectorAll('dl');
    final hasMarkedLists = lists.any(_inGlossary);
    for (final dl in lists) {
      // 混排文档只展示标记的资料，但正文 glossref 仍可指向其他定义列表。
      final listed = !hasMarkedLists || _inGlossary(dl);
      final group = (_ancestor(dl, 'section') ?? _ancestor(dl, 'article'))?.querySelector('h1,h2,h3,h4');
      final label = group == null ? section : EpubHtmlExtractor._noteText(group);
      final terms = <Element>[];
      final definitions = <Element>[];
      void flush() {
        final names = terms.map(EpubHtmlExtractor._noteText).where((v) => v.isNotEmpty).toList();
        if (names.isNotEmpty && definitions.isNotEmpty) {
          final ids = <String>{
            if (terms.first.parent?.localName == 'div') terms.first.parent!.id,
            for (final node in [...terms, ...definitions]) node.id,
            for (final term in terms) ...term.querySelectorAll('[id]').map((e) => e.id),
          }..remove('');
          final baseNames = terms
              .map((term) => EpubHtmlExtractor._noteText(term, baseOnly: true))
              .where((name) => name.isNotEmpty)
              .toList();
          final entry = GlossaryEntry(
            path,
            ids.firstOrNull ?? '',
            label.isEmpty ? '书内资料' : label,
            names,
            baseNames.isEmpty ? names : baseNames,
          );
          if (listed) _entries.add(entry);
          for (final dd in definitions) {
            _readDefinition(dd, base, entry);
          }
          for (final id in ids) {
            _targets[(path, id)] = entry;
          }
          for (final name in entry.searchNames) {
            _names.putIfAbsent(_key(name), () => entry);
          }
        }
        terms.clear();
        definitions.clear();
      }

      for (final node in dl.children.expand((e) => e.localName == 'div' ? e.children : [e])) {
        if (node.localName == 'dt') {
          if (definitions.isNotEmpty) flush();
          terms.add(node);
        } else if (node.localName == 'dd') {
          definitions.add(node);
        }
      }
      flush();
    }
  }

  void _readDefinition(Element dd, Uri base, GlossaryEntry entry) {
    for (final node in dd.querySelectorAll('audio, video')) {
      entry.media.add(_book._clip(node, base));
      node.remove();
    }
    for (final details in dd.querySelectorAll('details')) {
      final summary = details.children.where((child) => child.localName == 'summary').firstOrNull?..remove();
      final label = summary == null ? '展开补充资料' : EpubHtmlExtractor._noteText(summary);
      entry.spoilers[label] = EpubHtmlExtractor._noteText(details);
      details.remove();
    }
    for (final img in dd.querySelectorAll('img, image')) {
      final source = EpubHtmlExtractor._imageSource(img);
      if (source == null) continue;
      final uri = base.resolve(source);
      if (uri.hasScheme || uri.hasAuthority) continue;
      final figure = img.parent;
      final caption = figure?.localName == 'figure' ? figure?.querySelector('figcaption') : null;
      entry.images.add((
        path: uri.pathSegments.join('/'),
        caption: caption == null ? img.attributes['title'] ?? '' : EpubHtmlExtractor._noteText(caption),
      ));
      caption?.remove();
    }
    for (final link in dd.querySelectorAll('a[href]')) {
      if (!EpubHtmlExtractor._semantic(link, 'glossref')) continue;
      final uri = base.resolve(link.attributes['href']!);
      if (!uri.hasScheme && !uri.hasAuthority && uri.hasFragment) {
        entry.related[EpubHtmlExtractor._noteText(link)] = uri;
      }
    }
    for (final p in dd.querySelectorAll('p')) {
      final label = p.children.firstOrNull;
      if (label == null || (label.localName != 'strong' && label.localName != 'b')) continue;
      final key = EpubHtmlExtractor._noteText(label);
      final text = EpubHtmlExtractor._noteText(p);
      if ((key.endsWith('：') || key.endsWith(':')) && text.startsWith(key)) {
        entry.facts.add((key.substring(0, key.length - 1), text.substring(key.length).trim()));
        p.remove();
      }
    }
    final text = EpubHtmlExtractor._noteText(dd);
    entry.paragraphs.addAll(
      text.split('\n').where((line) => line.isNotEmpty && !entry.related.containsKey(line.trim())),
    );
  }
}
