import 'dart:io';

import 'package:archive/archive.dart';
import 'package:epubz/epubz.dart';
import 'package:flutter/services.dart';
import 'package:komga_reader/read/utils/epub_html_extractor.dart';
import 'package:komga_reader/common/model/epub_manifest.dart';

class EpubServerFiles {
  final HttpServer _server;
  final Archive _archive;
  late final extractor = EpubHtmlExtractor(_archive);
  final Map<String, String> _types;
  final List<String> chapters;

  EpubServerFiles._(this._server, this._archive, this._types, this.chapters);

  String get url => 'http://127.0.0.1:${_server.port}/';

  static Future<EpubServerFiles> open(String filename, EpubManifest manifest, Archive? local) async {
    if (local != null) {
      return _start(local, manifest, {for (final link in manifest.resources) link.resourcePath: link.type!});
    }
    final book = await EpubReader.openBook(File(filename).readAsBytes());
    final schema = book.Schema!;
    final package = schema.Package!;
    final directory = schema.ContentDirectoryPath!;
    final base = Uri(path: directory.isEmpty ? '/book/' : '/book/$directory/');
    final types = <String, String>{};
    for (final item in package.Manifest!.Items!) {
      final uri = base.resolve(item.Href!);
      if (uri.hasScheme || uri.hasAuthority || !uri.path.startsWith('/book/')) continue;
      types[uri.pathSegments.skip(1).join('/')] = item.MediaType!;
    }
    return _start(book.EpubArchive()!, manifest, types);
  }

  static Future<EpubServerFiles> _start(Archive archive, EpubManifest manifest, Map<String, String> types) async {
    // 与进度、目录和书签共用阅读顺序。
    final chapters = manifest.readingOrder.map((link) {
      final path = link.resourcePath;
      if (!types.containsKey(path)) throw FormatException('无效的 EPUB 章节引用: $path');
      return Uri(path: '/book/$path').path;
    }).toList();
    final html = await rootBundle.load('assets/index.html');
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final files = EpubServerFiles._(server, archive, types, chapters);
    server.listen((request) => files._serve(request, html));
    return files;
  }

  Future<void> _serve(HttpRequest request, ByteData html) async {
    final response = request.response;
    final segments = request.uri.pathSegments;
    if (request.uri.path == '/') {
      response.headers.contentType = ContentType.html;
      response.add(Uint8List.sublistView(html));
    } else {
      final path = segments.skip(1).join('/');
      final type = _types[path];
      final file = _archive.findFile(path);
      if (segments.first != 'book' || type == null || file == null || !file.isFile) {
        response.statusCode = HttpStatus.notFound;
      } else {
        try {
          response.headers.contentType = ContentType.parse(type);
          if (type.startsWith('audio/') || type.startsWith('video/')) {
            await _serveMedia(request, path, file.size);
          } else {
            response.add(file.rawContent!.readBytes());
          }
        } on SocketException {
          // 拖动进度或离开章节时 WebView 会取消旧请求。
          return;
        } catch (_) {
          response.statusCode = HttpStatus.internalServerError;
        }
      }
    }
    response.close();
  }

  Future<void> _serveMedia(HttpRequest request, String path, int length) async {
    final response = request.response;
    response.headers.set(HttpHeaders.acceptRangesHeader, 'bytes');
    var start = 0;
    var end = length;
    final range = RegExp(r'^bytes=(\d*)-(\d*)$').firstMatch(request.headers.value(HttpHeaders.rangeHeader) ?? '');
    if (range != null && request.method == 'GET') {
      final last = int.tryParse(range[2]!);
      if (range[1]!.isEmpty) {
        start = (length - (last ?? 0)).clamp(0, length);
      } else {
        start = int.tryParse(range[1]!) ?? length;
        if (last != null && last < length) end = last + 1;
      }
      if (start >= end) {
        response.statusCode = HttpStatus.requestedRangeNotSatisfiable;
        response.headers.set(HttpHeaders.contentRangeHeader, 'bytes */$length');
        return;
      }
      response.statusCode = HttpStatus.partialContent;
      response.headers.set(HttpHeaders.contentRangeHeader, 'bytes $start-${end - 1}/$length');
    }
    response.contentLength = end - start;
    if (request.method != 'HEAD') {
      await response.addStream(extractor.mediaFile(path).openRead(start, end));
    }
  }

  Future<void> close() async {
    await _server.close(force: true);
    await extractor.close();
  }
}
