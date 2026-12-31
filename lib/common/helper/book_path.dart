import 'package:path/path.dart' as p;

const localBookExtensions = ['epub', 'cbz', 'zip'];

bool isLocalBookPath(String path) => localBookExtensions.any((ext) => path.toLowerCase().endsWith('.$ext'));

// Komga 和阅读器可能使用不同的操作系统。
p.Context _style(String path) => path.startsWith('/') && !path.startsWith('//') ? p.posix : p.windows;

String? komgaPath(String value) {
  if (value.startsWith('file:')) {
    final uri = Uri.tryParse(value);
    if (uri == null) return null;
    try {
      value = uri.toFilePath(windows: uri.host.isNotEmpty || RegExp(r'^/[a-zA-Z]:/').hasMatch(uri.path));
    } on UnsupportedError {
      return null;
    }
  }
  final style = _style(value);
  return style.isAbsolute(value) ? style.normalize(value) : null;
}

bool sameKomgaPath(String a, String b) => _style(a) == _style(b) && _style(a).equals(a, b);

({String root, String path})? mapBookPath(String url, Map<String, String> mappings, {required bool manga}) {
  final source = komgaPath(url);
  if (source == null) return null;
  final ext = p.extension(source).toLowerCase();
  if (manga ? ext != '.cbz' && ext != '.zip' : ext != '.epub') return null;
  final style = _style(source);
  String? prefix;
  for (final key in mappings.keys) {
    if (_style(key) != style) continue;
    if ((prefix == null || key.length > prefix.length) && style.isWithin(key, source)) prefix = key;
  }
  if (prefix == null) return null;
  final root = mappings[prefix]!;
  final suffix = style.relative(source, from: prefix);
  final path = p.normalize(p.joinAll([root, ...style.split(suffix)]));
  return p.isWithin(root, path) ? (root: root, path: path) : null;
}
