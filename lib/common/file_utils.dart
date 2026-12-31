import 'dart:io';
import 'dart:convert';

import 'package:extended_image/extended_image.dart' show getCachedSizeBytes, clearDiskCachedImages;
import 'package:path/path.dart' as p;
import 'package:komga_reader/common/dio_client.dart';
import 'package:komga_reader/common/platform_value.dart';
import 'package:dio/dio.dart';

typedef StorageUsage = ({int books, int metadata, int cache, int fonts, int paper});

String formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  if (bytes < 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
}

class FileUtils {
  static String _safeFileName(String value) => value.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');

  static Future<List<int>?> downloadToBytes(String url, {CancelToken? cancelToken}) async {
    final response = await DioClient.instance.get<List<int>>(
      url,
      cancelToken: cancelToken,
      options: Options(
        responseType: ResponseType.bytes,
        headers: {'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'},
      ),
    );
    return response.data;
  }

  static File downloadFile(String bookId, {required bool manga}) =>
      File('${appDataDirectory.path}/local/${_safeFileName(bookId)}/book.${manga ? 'cbz' : 'epub'}');

  static bool hasDownload(String bookId, {required bool manga}) =>
      downloadFile(bookId, manga: manga).existsSync() && File('${appDataDirectory.path}/metadata/${_safeFileName(bookId)}-book.json').existsSync();

  // 新索引在独立目录生成，校验完成后才一起替换原包、索引和元数据。
  static Future<void> commitDownload(
    String id,
    String path,
    Map<String, Object> metadata, {
    required Future<void> Function(Directory) buildIndex,
  }) async {
    final dir = await _metadataDir;
    final stage = await dir.createTemp('download-');
    final index = Directory('${stage.path}/index');
    final entries = <FileSystemEntity, FileSystemEntity>{
      File(path): File('$path.part'),
      await indexDirectory(id, null): index,
    };
    final previous = <String, FileSystemEntity>{};
    final installed = <FileSystemEntity>[];
    try {
      await buildIndex(index);
      for (final entry in metadata.entries) {
        final target = File('${dir.path}/${_safeFileName(id)}-${entry.key}.json');
        entries[target] = await File('${stage.path}/${entry.key}').writeAsString(jsonEncode(entry.value));
      }
      // 同步移动不让其他读取插入到替换过程。
      for (final entry in entries.entries) {
        final old = entry.key;
        if (old.existsSync()) previous[old.path] = old.renameSync('${stage.path}/${p.basename(old.path)}');
        installed.add(entry.value.renameSync(old.path));
      }
    } catch (_) {
      for (final target in installed.reversed) {
        target.deleteSync(recursive: true);
      }
      for (final entry in previous.entries) {
        entry.value.renameSync(entry.key);
      }
      await stage.delete(recursive: true);
      rethrow;
    }
    await stage.delete(recursive: true);
  }

  static Future<String> getLocalDirectory() async {
    final localDir = Directory('${appDataDirectory.path}/local');
    await localDir.create(recursive: true);
    return localDir.path;
  }

  /// 获取本地图书目录
  ///
  /// [bookId] 图书 ID
  ///
  /// 返回图书目录的路径，如果不存在则创建
  static Future<String> getBookLocalDirectory(String bookId) async {
    final localDir = await getLocalDirectory();
    final bookDir = Directory('$localDir/${_safeFileName(bookId)}');
    await bookDir.create(recursive: true);
    return bookDir.path;
  }

  /// 获取 EPUB 文件的本地路径
  ///
  /// [bookId] 图书 ID
  ///
  /// 返回 EPUB 文件的完整路径
  static Future<String> getEpubFilePath(String bookId) async {
    final bookDir = await getBookLocalDirectory(bookId);
    return '$bookDir/book.epub';
  }

  static Future<String> getMangaFilePath(String bookId) async => '${await getBookLocalDirectory(bookId)}/book.cbz';

  /// 获取 metadata 文件夹路径
  ///
  /// 返回 metadata 文件夹的 Directory 对象，如果不存在则创建
  static Future<Directory> get _metadataDir async {
    final metadataDir = Directory('${appDataDirectory.path}/metadata');
    await metadataDir.create(recursive: true);
    return metadataDir;
  }

  static Future<Directory> indexDirectory(String id, String? directKey) async =>
      Directory('${(await _metadataDir).path}/${_safeFileName(id)}-${directKey ?? 'download'}.index');

  static Future<void> deleteIndex(String id, [String? directKey]) async {
    final dir = await indexDirectory(id, directKey);
    if (await dir.exists()) await dir.delete(recursive: true);
  }

  /// 保存 manifest 到 metadata 目录
  ///
  /// [bookId] 图书 ID
  /// [manifest] manifest 数据（Map 或可序列化的对象）
  ///
  /// 返回保存的文件路径
  static Future<String> saveMetadataJson(String bookId, String key, dynamic data) async {
    final dir = await _metadataDir;
    final filePath = '${dir.path}/${_safeFileName(bookId)}-$key.json';
    final file = File(filePath);

    await file.writeAsString(jsonEncode(data));
    return filePath;
  }

  static Future<Map<String, dynamic>?> loadMetadataJson(String bookId, String key) async {
    final dir = await _metadataDir;
    final filePath = '${dir.path}/${_safeFileName(bookId)}-$key.json';
    final file = File(filePath);
    if (!file.existsSync()) {
      return null;
    }
    final content = await file.readAsString();
    return jsonDecode(content);
  }

  static Future<void> deleteMetadataJson(String bookId, String key) async {
    final dir = await _metadataDir;
    final filePath = '${dir.path}/${_safeFileName(bookId)}-$key.json';
    final file = File(filePath);
    if (file.existsSync()) {
      file.deleteSync();
    }
  }

  /// 保存封面图片到 metadata 目录
  ///
  /// [bookId] 图书 ID
  /// [imageData] 图片数据（List\<int>）
  ///
  /// 返回保存的文件路径
  static Future<String> saveCoverToMetadata(String bookId, List<int> imageData) async {
    final dir = await _metadataDir;
    final filePath = '${dir.path}/${_safeFileName(bookId)}.jpg';
    final file = File(filePath);
    await file.writeAsBytes(imageData);
    return filePath;
  }

  static Future<String?> getCoverFromMetaData(String bookId) async {
    final dir = await _metadataDir;
    final filePath = '${dir.path}/${_safeFileName(bookId)}.jpg';
    final file = File(filePath);
    if (!file.existsSync()) {
      return null;
    }
    return filePath;
  }

  static Future<void> deleteCoverFromMetaData(String bookId) async {
    final dir = await _metadataDir;
    final filePath = '${dir.path}/${_safeFileName(bookId)}.jpg';
    final file = File(filePath);
    if (file.existsSync()) {
      file.deleteSync();
    }
  }

  static Directory get fontsDirectory => Directory(p.join(appDataDirectory.path, 'fonts'));

  static Stream<File> get _paperFiles => appDataDirectory
      .list(followLinks: false)
      .where((entry) => entry is File && p.basename(entry.path).startsWith('paper-'))
      .cast<File>();

  static Future<int> _size(Stream<FileSystemEntity> entries) async {
    var bytes = 0;
    await for (final entry in entries) {
      if (entry is File) bytes += (await entry.stat()).size;
    }
    return bytes;
  }

  static Future<StorageUsage> storageUsage() async => (
    books: await _size(Directory(await getLocalDirectory()).list(recursive: true, followLinks: false)),
    metadata: await _size((await _metadataDir).list(recursive: true, followLinks: false)),
    cache: await getCachedSizeBytes(),
    fonts: await fontsDirectory.exists() ? await _size(fontsDirectory.list(followLinks: false)) : 0,
    paper: await _size(_paperFiles),
  );

  static Future<void> clearLibraryFiles() async {
    await clearDiskCachedImages();
    await Directory(await getLocalDirectory()).delete(recursive: true);
    await (await _metadataDir).delete(recursive: true);
    await for (final file in _paperFiles) {
      await file.delete();
    }
  }
}
