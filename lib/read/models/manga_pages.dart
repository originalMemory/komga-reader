import 'dart:convert';
import 'dart:io' hide ZLibDecoder;
import 'dart:ui' as ui;

import 'package:archive/archive.dart';
import 'package:collection/collection.dart' show compareAsciiLowerCaseNatural;
import 'package:extended_image/extended_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/helper/offline_index.dart';
import 'package:komga_reader/read/utils/epub_html_extractor.dart' show EpubHtmlExtractor;
import 'package:komga_reader/read/utils/manga_crop.dart';
import 'package:komga_reader/common/model/book_pages.dart';
import 'package:path/path.dart' as p;
import 'package:xml/xml.dart';

typedef MangaChapter = ({int page, String title});

class MangaPages {
  final List<BookPageInfo> info;
  final List<ImageProvider> images;
  final InputFileStream? _input;
  final ArchiveFile? _comicInfo;
  late final _metadata = _readMetadata();
  late final _markers = <int, XmlElement>{
    for (final page in _metadata?.findAllElements('Page') ?? const <XmlElement>[])
      ?int.tryParse(page.getAttribute('Image') ?? ''): page,
  };
  final _doublePages = <int>{};
  final crops = <int, ({Rect rect, Size size})?>{};
  String? _thumbnailPrefix;
  List<MangaChapter>? _savedChapters;
  late final chapters = _savedChapters ?? _chapters();
  Iterable<ArchiveFile> get archiveImages => images.cast<_ArchiveImage>().map((image) => image.file);
  int get length => info.length;

  String? get title {
    final value = _metadata?.getElement('Title')?.innerText.trim();
    return value == null || value.isEmpty ? null : value;
  }

  bool get rtl => _metadata?.getElement('Manga')?.innerText.trim() == 'YesAndRightToLeft';

  bool isDoublePage(int index) {
    final page = info[index];
    return (page.height > 0 && page.width > page.height) || _doublePages.contains(index);
  }

  MangaPages._(this.info, this.images, [this._input, this._comicInfo]) {
    if (images.isEmpty) throw StateError('漫画没有可读页面');
  }

  factory MangaPages.online(String id, List<BookPageInfo> pages) {
    final prefs = GlobalConstant.instance;
    final cookie = prefs.commonBox.get('rememberMeCookie') as String?;
    final base = '${prefs.baseUrl}/api/v1/books/$id/pages';
    // 明确请求图片，避免 Komga 把 PDF 原始单页交给图片解码器。
    final headers = {'Accept': 'image/*', if (cookie != null && cookie.isNotEmpty) 'Cookie': cookie};
    return MangaPages._(pages, [
      for (final page in pages) ExtendedNetworkImageProvider('$base/${page.number}', headers: headers, cache: false),
    ]);
  }

  static Future<MangaPages> local(
    String path,
    List<BookPageInfo> pages, {
    required String id,
    required String revision,
    String? directKey,
    Directory? indexDirectory,
    IndexProgress? progress,
  }) async {
    final book = MangaPages._open(path, pages);
    try {
      final store = await OfflineIndex.ensure(
        id: id,
        path: path,
        kind: 'manga',
        revision: revision,
        directKey: directKey,
        destination: indexDirectory,
        build: (dir) => book._buildIndex(dir, progress),
      );
      book._thumbnailPrefix = '${store.directory.path}/${store.data['prefix']}';
      book._savedChapters = [for (final c in store.data['chapters']) (page: c[0] as int, title: c[1] as String)];
      final sizes = store.data['sizes'] as List;
      for (final (i, raw) in sizes.indexed) {
        if (raw == null) continue;
        final v = List<num>.from(raw);
        book.crops[i] = (
          size: Size(v[0].toDouble(), v[1].toDouble()),
          rect: Rect.fromLTRB(v[2].toDouble(), v[3].toDouble(), v[4].toDouble(), v[5].toDouble()),
        );
      }
      return book;
    } catch (_) {
      book.close();
      rethrow;
    }
  }

  Future<Map<String, dynamic>> _buildIndex(Directory dir, IndexProgress? progress) async {
    final sizes = <List<num>?>[];
    progress?.call(0, length);
    final prefix = DateTime.now().microsecondsSinceEpoch;
    for (final (i, image) in images.indexed) {
      final file = (image as _ArchiveImage).file;
      try {
        sizes.add(await writeThumbnail(file.rawContent!.readBytes(), '${dir.path}/$prefix-$i.jpg'));
      } on FileSystemException {
        rethrow;
      } catch (_) {
        sizes.add(null);
      }
      progress?.call(i + 1, length);
    }
    return <String, dynamic>{
      'prefix': prefix,
      'sizes': sizes,
      'chapters': [
        for (final chapter in _chapters()) [chapter.page, chapter.title],
      ],
    };
  }

  // 临时阅读只在内存中建立页序。ComicInfo 可能只列了带书签的几页。
  static Future<MangaPages> external(String path) async {
    final book = MangaPages._open(path, null);
    try {
      for (final (index, image) in book.images.indexed) {
        final file = (image as _ArchiveImage).file;
        final marker = book._markers[index];
        if (bool.tryParse(marker?.getAttribute('DoublePage') ?? '', caseSensitive: false) == true) {
          book._doublePages.add(index);
        }
        var width = int.tryParse(marker?.getAttribute('ImageWidth') ?? '') ?? 0;
        var height = int.tryParse(marker?.getAttribute('ImageHeight') ?? '') ?? 0;
        if (width <= 0 || height <= 0) (width, height) = await _imageSize(file);
        final ext = p.posix.extension(file.name).substring(1).toLowerCase();
        book.info.add(
          BookPageInfo(
            fileName: file.name,
            height: height,
            mediaType: ext == 'jpg' ? 'image/jpeg' : 'image/$ext',
            number: index + 1,
            size: '',
            sizeBytes: file.size,
            width: width,
          ),
        );
      }
      if (book.info.every((page) => page.width == 0)) throw StateError('漫画没有可读页面');
      return book;
    } catch (_) {
      book.close();
      rethrow;
    }
  }

  // 双页配对需要原图尺寸。常见的存储和 Deflate 条目先只读文件头，不解码像素。
  static Future<(int, int)> _imageSize(ArchiveFile file) async {
    const header = 64 * 1024;
    final data = file.rawContent!;
    Future<(int, int)> dimensions(Uint8List bytes) async {
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      ui.ImageDescriptor? descriptor;
      try {
        descriptor = await ui.ImageDescriptor.encoded(buffer);
        return (descriptor.width, descriptor.height);
      } finally {
        descriptor?.dispose();
        buffer.dispose();
      }
    }

    try {
      if (file.size > header) {
        final stream = file.compression == CompressionType.deflate
            ? const ZLibDecoder().decodeLazy(data.getStream(decompress: false).subset(), raw: true)
            : data.getStream();
        try {
          return await dimensions(stream.peekBytes(header).toUint8List());
        } catch (_) {
          // 大型 EXIF 或部分图片格式需要完整条目才能读出尺寸。
        }
      }
      return await dimensions(data.readBytes());
    } catch (_) {
      // 保留损坏页的位置，不让后续的目录页码错位。
      return (0, 0);
    }
  }

  factory MangaPages._open(String path, List<BookPageInfo>? pages) {
    final input = InputFileStream(path);
    try {
      final archive = ZipDecoder().decodeStream(input, throwOnError: true);
      String normalize(String name) => p.posix.normalize(name.replaceAll('\\', '/'));
      final files = <String, ArchiveFile>{};
      final byName = <String, ArchiveFile?>{};
      final metadata = <String, ArchiveFile>{};
      for (final entry in archive) {
        if (!entry.isFile) continue;
        final path = normalize(entry.name);
        if (pages == null && (entry.isSymbolicLink || path.split('/').any((s) => s.startsWith('.') || s == '__MACOSX'))) {
          continue;
        }
        final name = p.posix.basename(path);
        if (name.toLowerCase() == 'comicinfo.xml') metadata[p.posix.dirname(path)] = entry;
        files[path] = entry;
        // 接口只给文件名时，同名图片不能随意匹配。
        byName.update(name, (_) => null, ifAbsent: () => entry);
      }
      final images = <_ArchiveImage>[];
      if (pages == null) {
        final paths = files.keys.where(EpubHtmlExtractor.imagePath.hasMatch).toList()..sort(compareAsciiLowerCaseNatural);
        for (final path in paths) {
          images.add(_ArchiveImage(files[path]!));
        }
      } else {
        // 下载与路径映射始终沿用 Komga 页序。
        for (final page in pages) {
          final name = normalize(page.fileName);
          final file = files[name] ?? byName[name];
          if (file == null) throw FormatException('压缩包中找不到第 ${page.number} 页：$name');
          images.add(_ArchiveImage(file));
        }
      }
      // 只接受根目录或整卷共有外层目录的标记，单话内的页码相对该话从零开始。
      final comicInfo =
          metadata['.'] ??
          metadata.entries
              .where((dir) => images.every((image) => normalize(image.file.name).startsWith('${dir.key}/')))
              .firstOrNull
              ?.value;
      return MangaPages._(pages ?? [], images, input, comicInfo);
    } catch (_) {
      input.closeSync();
      rethrow;
    }
  }

  ImageProvider thumbnail(int index) {
    if (_thumbnailPrefix case final prefix?) return FileImage(File('$prefix-$index.jpg'));
    if (_input != null) return ResizeImage(images[index], width: 512, height: 512, policy: ResizeImagePolicy.fit);
    final image = images[index] as ExtendedNetworkImageProvider;
    return ExtendedNetworkImageProvider('${image.url}/thumbnail', headers: image.headers, cache: false);
  }

  XmlElement? _readMetadata() {
    if (_comicInfo == null) return null;
    try {
      return XmlDocument.parse(utf8.decode(_comicInfo.rawContent!.readBytes())).rootElement;
    } catch (_) {
      return null;
    }
  }

  List<MangaChapter> _chapters() {
    final labels = <MangaChapter>[];
    for (final page in _markers.keys.toList()..sort()) {
      final title = _markers[page]!.getAttribute('Bookmark')?.trim();
      if (title != null && title.isNotEmpty && page >= 0 && page < length) {
        labels.add((page: page, title: title));
      }
    }
    if (labels.isNotEmpty) return labels;
    final entries = <MangaChapter>[];
    String? previous;
    for (final (page, image) in images.indexed) {
      final name = image is _ArchiveImage ? image.file.name : info[page].fileName;
      final path = p.posix.dirname(name.replaceAll('\\', '/'));
      if (path != previous && path != '.') entries.add((page: page, title: path));
      previous = path;
    }
    if (entries.length < 2) return const [];
    // 保留嵌套分章的上层名称，去掉整本书共有的外层文件夹。
    var prefix = p.posix.dirname(entries.first.title);
    while (prefix != '.' && prefix != '/' && !entries.every((entry) => entry.title.startsWith('$prefix/'))) {
      prefix = p.posix.dirname(prefix);
    }
    if (prefix == '.' || prefix == '/') return entries;
    return [for (final entry in entries) (page: entry.page, title: entry.title.substring(prefix.length + 1))];
  }

  void close() => _input?.closeSync();
}

class _ArchiveImage extends ImageProvider<ArchiveFile> {
  final ArchiveFile file;
  const _ArchiveImage(this.file);

  @override
  Future<ArchiveFile> obtainKey(ImageConfiguration configuration) => SynchronousFuture(file);

  @override
  ImageStreamCompleter loadImage(ArchiveFile key, ImageDecoderCallback decode) =>
      MultiFrameImageStreamCompleter(codec: _decode(decode), scale: 1);

  Future<ui.Codec> _decode(ImageDecoderCallback decode) async =>
      decode(await ui.ImmutableBuffer.fromUint8List(file.rawContent!.readBytes()));
}
