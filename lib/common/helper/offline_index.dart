import 'dart:convert';
import 'dart:io';

import 'package:komga_reader/common/file_utils.dart';

typedef IndexProgress = void Function(int completed, int total);

/// 下载副本和映射直读各有自己的索引，版本变化只重读本地原包。
class OfflineIndex {
  final Directory directory;
  final Map<String, dynamic> data;
  const OfflineIndex(this.directory, this.data);

  static const version = 1;
  static final _pending = <String, Future<OfflineIndex>>{};

  static Future<OfflineIndex> ensure({
    required String id,
    required String path,
    required String kind,
    required String revision,
    required Future<Map<String, dynamic>> Function(Directory) build,
    String? directKey,
    Directory? destination,
  }) async {
    final dir = destination ?? await FileUtils.indexDirectory(id, directKey);
    final stat = await File(path).stat();
    final source = '$kind:$revision:${stat.size}:${stat.modified.microsecondsSinceEpoch}';
    final active = _pending[dir.path];
    if (active != null) {
      final result = await active;
      if (result.data['source'] == source) return result;
    }
    Future<OfflineIndex> prepare() async {
      final marker = File('${dir.path}/index.json');
      if (await marker.exists()) {
        final saved = jsonDecode(await marker.readAsString()) as Map<String, dynamic>;
        if (saved['version'] == version && saved['source'] == source) {
          return OfflineIndex(dir, saved);
        }
      }
      final staging = await dir.parent.createTemp('index-');
      try {
        final data = await build(staging);
        data['version'] = version;
        data['source'] = source;
        await File('${staging.path}/index.json').writeAsString(jsonEncode(data));
        if (await dir.exists()) await dir.delete(recursive: true);
        await staging.rename(dir.path);
        return OfflineIndex(dir, data);
      } catch (_) {
        if (await staging.exists()) await staging.delete(recursive: true);
        rethrow;
      }
    }

    return _pending[dir.path] = prepare().whenComplete(() {
      _pending.remove(dir.path);
    });
  }
}
