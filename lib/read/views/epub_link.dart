import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_inappwebview/flutter_inappwebview.dart' show InAppBrowser, WebUri;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/common/ui/reader_window.dart';
import 'package:komga_reader/read/views/epub_media.dart';
import 'package:komga_reader/common/ui/confirm_action.dart';
import 'package:komga_reader/common/ui/reader_panel.dart';
import 'package:komga_reader/read/cubits/epub_reader_base_cubit.dart';
import 'package:komga_reader/read/cubits/epub_reader_format_cubit.dart';
import 'package:komga_reader/read/models/html_content.dart';
import 'package:komga_reader/read/utils/epub_html_extractor.dart';

import 'epub_glossary_gallery.dart';

part 'epub_glossary_card.dart';

typedef EpubJump = Future<void> Function(int chapter, String anchor);

Uint8List? _readImage(EpubHtmlExtractor book, Map<String, Uint8List?> cache, String? path) {
  if (path == null) return null;
  return cache.putIfAbsent(path, () {
    try {
      return book.readResource(path);
    } on FormatException {
      return null;
    }
  });
}

void openChapterImage(BuildContext context, EpubReaderFormatCubit reader, HtmlContent tapped, EpubJump jump) {
  if (tapped.imageLink case final link?) {
    openEpubLink(context, reader, link, jump);
    return;
  }
  final images = reader.currentChapter.blocks.where((block) => block.isImage).toList();
  // 同一张图可能在章内出现多次，按正文偏移定位这一次点击。
  final initial = images.indexWhere((image) => image.offset == tapped.offset);
  final originals = <String, Uint8List?>{};
  Uint8List? imageAt(int i) {
    final image = images[i];
    return _readImage(reader.extractor, originals, image.originalImagePath) ?? image.imageBytes;
  }

  showEpubImages(context, imageAt, count: images.length, initial: initial);
}

Future<void> openWebImages(
  BuildContext context,
  EpubHtmlExtractor book,
  List<dynamic> images,
  int initial,
  Future<Uint8List?> Function(int) readInline,
) async {
  final pictures = <String, Uint8List?>{};
  final inline = <int, Future<Uint8List?>>{};
  FutureOr<Uint8List?> imageAt(int i) {
    final image = images[i];
    final original = _readImage(book, pictures, image['original']);
    if (original != null) return original;
    final src = image['src'];
    if (src is int) return inline.putIfAbsent(src, () => readInline(src));
    return _readImage(book, pictures, src as String);
  }

  await showEpubImages(context, imageAt, count: images.length, initial: initial);
}

void missingEpubLink() => ReaderWindow.notice('未找到链接目标', type: NotifyType.failure);

void showEpubNote(BuildContext context, String? note) {
  if (note == null || note.isEmpty) return missingEpubLink();
  BookDialog.show<void>(
    context: context,
    builder: (_) => BookDialog(
      title: '注释',
      icon: Icons.auto_stories_outlined,
      child: SelectableText(note, style: const TextStyle(fontSize: 16, height: 1.65)),
    ),
  );
}

Future<void> openEpubLink(BuildContext context, EpubReaderBaseCubit reader, BookLink link, EpubJump jump) async {
  final href = Uri.tryParse(link.href);
  if (href == null || link.href.isEmpty) return missingEpubLink();
  if ((href.scheme == 'https' || href.scheme == 'http') && href.host.isNotEmpty) {
    final open = await confirmAction(context, title: '打开外部链接', message: link.href, action: '在浏览器打开');
    if (!open) return;
    try {
      await InAppBrowser.openWithSystemBrowser(url: WebUri.uri(href));
    } catch (_) {
      ReaderWindow.notice('无法打开外部链接', type: NotifyType.error);
    }
    return;
  }
  if (href.hasScheme || href.hasAuthority) return missingEpubLink();
  try {
    final chapters = reader.manifest.readingOrder;
    final uri = Uri(path: '/${chapters[reader.curIndex.chapter].resourcePath}').resolveUri(href);
    final path = uri.pathSegments.join('/');
    final anchor = Uri.decodeComponent(uri.fragment);
    if (EpubHtmlExtractor.imagePath.hasMatch(path)) {
      final bytes = reader.extractor.readResource(path);
      await showEpubImages(context, (_) => bytes);
      return;
    }
    if (link.glossary && anchor.isNotEmpty) {
      final entry = reader.glossary.resolve(path, anchor);
      if (entry != null) {
        await showGlossaryCard(context, reader, entry, jump);
        return;
      }
    }
    final chapter = chapters.indexWhere((entry) => entry.resourcePath == path);
    if (chapter < 0 && !RegExp(r'\.x?html?$', caseSensitive: false).hasMatch(path)) return missingEpubLink();
    if (link.note || chapter < 0) {
      showEpubNote(context, reader.noteText(chapter, path, anchor));
      return;
    }
    await jump(chapter, anchor);
  } on FormatException {
    missingEpubLink();
  }
}
