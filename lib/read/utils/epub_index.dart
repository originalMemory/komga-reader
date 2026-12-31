part of 'epub_html_extractor.dart';

/// 主索引只存章节偏移与累计字数，图鉴、插画及注音在使用时才读取。
class EpubIndex {
  final String directory;
  final List<int> offsets;
  final List<int> words;
  final List<int> skipped;
  final ({int chapter, String anchor})? body;

  EpubIndex(this.directory, Map<String, dynamic> data)
    : offsets = List<int>.from(data['offsets']),
      words = List<int>.from(data['words']),
      skipped = List<int>.from(data['skipped']),
      body = data['body'] == null ? null : (chapter: data['body'][0] as int, anchor: data['body'][1] as String);

  String get textFile => '$directory/content.txt';

  String text(int chapter) {
    final file = File(textFile).openSync();
    try {
      file.setPositionSync(offsets[chapter]);
      return utf8.decode(file.readSync(offsets[chapter + 1] - offsets[chapter]));
    } finally {
      file.closeSync();
    }
  }

  late final _ruby = jsonDecode(File('$directory/ruby.json').readAsStringSync()) as Map;
  Iterable<(int, String)> readings(int chapter) sync* {
    for (final pair in _ruby['$chapter'] ?? const []) {
      yield (pair[0] as int, pair[1] as String);
    }
  }

  static Future<Map<String, dynamic>> build(
    String path,
    EpubManifest manifest,
    Directory dir, [
    IndexProgress? progress,
  ]) async {
    if (progress == null) return _generate(path, manifest, dir.path, null);
    final updates = ReceivePort()..listen((n) => progress(n, manifest.readingOrder.length));
    try {
      return await _generate(path, manifest, dir.path, updates.sendPort);
    } finally {
      updates.close();
    }
  }

  // 保持独立作用域，避免 Isolate 捕获下载弹窗的进度回调。
  static Future<Map<String, dynamic>> _generate(String path, EpubManifest manifest, String dir, SendPort? port) =>
      Isolate.run(() => _write(path, manifest, dir, port));

  static Map<String, dynamic> _write(String path, EpubManifest manifest, String dir, SendPort? port) {
    final input = InputFileStream(path);
    final output = File('$dir/content.txt').openSync(mode: FileMode.write);
    try {
      final extractor = EpubHtmlExtractor(ZipDecoder().decodeStream(input, throwOnError: true));
      final glossary = EpubGlossary(extractor, manifest);
      final offsets = [0], words = [0], skipped = <int>[];
      final ruby = <String, List<List<Object>>>{};
      final spaces = RegExp(r'[\s\uFFFC]+');
      var last = -1;
      final companion = glossary._collect(manifest, (i, body) {
        final readings = <(int, String)>[];
        if (body == null) skipped.add(i);
        final text = body == null ? '' : EpubHtmlExtractor._searchText(body, readings);
        if (readings.isNotEmpty) {
          ruby['$i'] = [
            for (final (at, value) in readings) [at, value],
          ];
        }
        final bytes = utf8.encode(text);
        output.writeFromSync(bytes);
        offsets.add(offsets.last + bytes.length);
        words.add(words.last + text.replaceAll(spaces, '').length);
        if (port == null) return;
        final percent = (i + 1) * 100 ~/ manifest.readingOrder.length;
        if (percent != last) port.send(i + 1);
        last = percent;
      });
      File('$dir/ruby.json').writeAsStringSync(jsonEncode(ruby));
      File('$dir/glossary.json').writeAsStringSync(jsonEncode(glossary._export()));
      File('$dir/images.json').writeAsStringSync(jsonEncode(companion.images.map((i) => i.toJson()).toList()));
      return <String, dynamic>{
        'offsets': offsets,
        'words': words,
        'skipped': skipped,
        if (glossary.body case final body?) 'body': [body.chapter, body.anchor],
      };
    } finally {
      output.closeSync();
      input.closeSync();
    }
  }

  EpubGlossary glossary(EpubHtmlExtractor book) {
    final json = jsonDecode(File('$directory/glossary.json').readAsStringSync()) as Map;
    return EpubGlossary._restore(book, body, json);
  }

  EpubCompanion companion(EpubGlossary glossary) {
    final images = jsonDecode(File('$directory/images.json').readAsStringSync()) as List;
    return (entries: glossary._entries, images: [for (final image in images) EpubIllustration.fromJson(image)]);
  }
}
