import 'dart:io';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kDebugMode, debugPrint;
import 'package:flutter/services.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/helper/event_util.dart';
import 'package:komga_reader/common/file_utils.dart';
import 'package:path/path.dart' as p;

abstract final class ReaderFonts {
  // 字体和文件副本只属于本机，不随阅读设置迁移到其他设备。
  static const _key = 'epubReaderFont';
  static String get selected => GlobalConstant.instance.commonBox.get(_key, defaultValue: '') as String;
  static set selected(String family) {
    GlobalConstant.instance.commonBox.put(_key, family);
    EventUtil.fire(const NovelReadConfigChangedEvent());
  }

  static const _labels = {
    '': '默认字体',
    'Microsoft YaHei': '微软雅黑',
    'Noto Sans SC': '思源黑体（Google）',
    'Noto Sans CJK SC': '思源黑体（Google CJK）',
    'NotoSansCJK · zh-Hans': '思源黑体（简体中文）',
    'NotoSerifCJK · zh-Hans': '思源宋体（简体中文）',
    'Source Han Sans SC': '思源黑体',
    'Source Han Serif SC': '思源宋体',
    'Resource Han Rounded CN': '资源圆体',
    'SimSun': '宋体',
    'KaiTi': '楷体',
    'SimHei': '黑体',
    'FangSong': '仿宋',
    'PingFang SC': '苹方',
    'Songti SC': '宋体',
    'Kaiti SC': '楷体',
    'sans-serif': '无衬线体',
    'serif': '衬线体',
    'monospace': '等宽体',
  };

  static bool imported(String family) => family.startsWith('@');
  static String label(String family) => imported(family) ? family.substring(1) : _labels[family] ?? family;

  static Map<String, List<dynamic>> _androidFiles = {};
  static List<String>? _system;

  static Future<List<String>> system() async {
    final families = <String>{};
    if (Platform.isAndroid) {
      families.addAll(['sans-serif', 'serif', 'monospace']);
      _androidFiles =
          await const MethodChannel('komga/reader').invokeMapMethod<String, List<dynamic>>('systemFonts') ?? {};
      families.addAll(_androidFiles.keys);
    } else if (Platform.isLinux) {
      final result = await Process.run('fc-list', ['--format=%{family[0]}\\n']);
      families.addAll((result.stdout as String).split('\n'));
    } else {
      families.addAll(await const MethodChannel('komga/window').invokeListMethod<String>('fontFamilies') ?? []);
    }
    families.remove('');
    return _system = [
      for (final name in _labels.keys)
        if (families.remove(name)) name,
      ...(families.toList()..sort()),
    ];
  }

  static Directory get _directory => FileUtils.fontsDirectory;
  static File _file(String family) => File(p.join(_directory.path, family));
  // Flutter 不支持卸载已注册的字体，同名文件移除后再次导入需换一个运行时名称。
  static final _loaded = <String, String>{};
  static int _serial = 0;
  static String? familyFor(String name) => imported(name) || _androidFiles.containsKey(name) ? _loaded[name] : name;

  static List<String> get copies => _directory.existsSync()
      ? (_directory.listSync().whereType<File>().map((file) => p.basename(file.path)).where(imported).toList()..sort())
      : [];

  static Future<void> restore() async {
    final name = selected;
    if (name.isEmpty) return;
    try {
      if (!imported(name) && !(_system ?? await system()).contains(name)) {
        selected = '';
        return;
      }
      await load(name);
    } catch (e) {
      if (kDebugMode) debugPrint('恢复正文字体失败: $e');
      selected = '';
    }
  }

  static Future<void> load(String name, [Uint8List? bytes]) async {
    if (familyFor(name) != null) return;
    if (_androidFiles[name] case [String path, int index]) {
      bytes = await File(path).readAsBytes();
      // Flutter 只读 TTC 的第一款字体，在内存副本中把首个目录偏移指向系统指定的字体。
      if (index > 0) {
        final data = ByteData.sublistView(bytes);
        data.setUint32(12, data.getUint32(12 + index * 4));
      }
    } else {
      bytes ??= await _file(name).readAsBytes();
      final data = ByteData.sublistView(bytes);
      if (bytes.length < 12 || !const {0x00010000, 0x4f54544f, 0x74727565}.contains(data.getUint32(0))) {
        throw const FormatException('请选择 TTF 或 OTF 单字体文件');
      }
      final tables = data.getUint16(4);
      if (tables == 0 || 12 + tables * 16 > bytes.length) throw const FormatException('字体表不完整');
    }
    final alias = 'ReaderFont${_serial++}';
    await ui.loadFontFromList(bytes, fontFamily: alias);
    _loaded[name] = alias;
  }

  static Future<String?> pick() async {
    const extensions = ['ttf', 'otf'];
    // Android 文件提供方可能把字体标成通用二进制文件。
    final file = await FilePicker.pickFile(
      dialogTitle: '导入正文字体',
      type: Platform.isAndroid ? FileType.any : FileType.custom,
      allowedExtensions: Platform.isAndroid ? null : extensions,
    );
    if (file == null) return null;
    if (!extensions.contains(file.extension?.toLowerCase())) throw const FormatException('不支持的字体扩展名');
    final family = '@${p.basename(file.name)}';
    if (await _file(family).exists()) {
      await load(family);
      return family;
    }
    final bytes = await file.readAsBytes();
    await _directory.create(recursive: true);
    try {
      await load(family, bytes);
      await _file(family).writeAsBytes(bytes);
    } catch (_) {
      _loaded.remove(family);
      rethrow;
    }
    return family;
  }

  static Future<void> clearCopies() async {
    if (await _directory.exists()) await _directory.delete(recursive: true);
    _loaded.removeWhere((family, _) => imported(family));
  }

  static Future<void> remove(String family) async {
    await _file(family).delete();
    if (selected == family) selected = '';
    _loaded.remove(family);
  }
}
