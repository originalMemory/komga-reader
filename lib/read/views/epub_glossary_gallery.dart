import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' show ImageFilter;
import 'dart:ui' as ui show Codec, ImmutableBuffer;

import 'package:flutter/foundation.dart' show SynchronousFuture;

import 'package:extended_image/extended_image.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/common/ui/ui_motion.dart';
import 'package:komga_reader/common/platform_value.dart';
import 'package:komga_reader/read/utils/epub_html_extractor.dart';
import 'package:komga_reader/read/views/epub_bg_view.dart';

const _broken = Center(child: Icon(Icons.broken_image_outlined));
const _shadows = [Shadow(color: Colors.black87, blurRadius: 5), Shadow(color: Colors.black54, blurRadius: 2)];

class EpubArtImage extends ImageProvider<(Object, Object)> {
  final EpubHtmlExtractor book;
  final String? path;
  final EpubIllustration? inline;
  const EpubArtImage(this.book, this.path, {this.inline});

  @override
  Future<(Object, Object)> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture((book.imageKey, path ?? inline!));

  @override
  ImageStreamCompleter loadImage((Object, Object) key, ImageDecoderCallback decode) =>
      MultiFrameImageStreamCompleter(codec: _decode(decode), scale: 1);

  Future<ui.Codec> _decode(ImageDecoderCallback decode) async {
    final bytes = path == null ? inline!.readInline(book) : book.readResource(path!);
    return decode(await ui.ImmutableBuffer.fromUint8List(bytes));
  }
}

Widget _photo(ImageProvider image) => Builder(
  builder: (context) {
    // 每页单独记录缩放、拖动后的实际绘制范围。
    Rect? bounds;
    return GestureDetector(
      onTapUp: (tap) {
        if (bounds?.contains(tap.localPosition) == false) Navigator.pop(context);
      },
      child: ExtendedImage(
        image: image,
        fit: BoxFit.contain,
        mode: ExtendedImageMode.gesture,
        initGestureConfigHandler: (_) => GestureConfig(inPageView: true),
        afterPaintImage: (_, rect, _, _) => bounds = rect,
      ),
    );
  },
);

Future<int> showEpubImages(
  BuildContext context,
  FutureOr<Uint8List?> Function(int) imageAt, {
  int count = 1,
  int initial = 0,
}) {
  Widget photo(Uint8List? bytes) => bytes == null ? _broken : _photo(MemoryImage(bytes));
  return _showGallery(context, count, initial, (i) {
    final bytes = imageAt(i);
    if (bytes is! Future<Uint8List?>) return photo(bytes);
    return FutureBuilder<Uint8List?>(
      future: bytes,
      builder: (_, snapshot) =>
          snapshot.connectionState == ConnectionState.done ? photo(snapshot.data) : const SizedBox.shrink(),
    );
  });
}

Future<int> showEpubAlbum(
  BuildContext context,
  EpubHtmlExtractor book,
  List<EpubIllustration> images,
  int initial,
  ValueChanged<EpubIllustration> onLocate,
) => _showGallery(
  context,
  images.length,
  initial,
  (i) {
    final image = images[i];
    return _photo(EpubArtImage(book, image.original ?? image.path, inline: image));
  },
  illustrations: images,
  onLocate: onLocate,
);

Future<int> _showGallery(
  BuildContext context,
  int count,
  int initial,
  Widget Function(int) photo, {
  List<EpubIllustration>? illustrations,
  ValueChanged<EpubIllustration>? onLocate,
}) async {
  var current = initial;
  final zoom = ExtendedPageController(initialPage: current, keepPage: false);
  final route = DialogRoute<EpubIllustration>(
    context: context,
    barrierColor: Colors.black87,
    animationStyle: UiMotion.dialog(context),
    builder: (ctx) => StatefulBuilder(
      builder: (_, refresh) {
        final images = ExtendedImageGesturePageView.builder(
          controller: zoom,
          itemCount: count,
          onPageChanged: (i) => refresh(() => current = i),
          itemBuilder: (_, i) => photo(i),
        );
        void showZoomedPage(int i) {
          if (MediaQuery.disableAnimationsOf(ctx)) {
            zoom.jumpToPage(i);
          } else {
            zoom.animateToPage(i, duration: UiMotion.enter, curve: Curves.easeOutCubic);
          }
        }
        return _frame(current, count, showZoomedPage, images, dialog: ctx, illustration: illustrations?[current]);
      },
    ),
  );
  final selected = await Navigator.of(context, rootNavigator: true).push(route);
  route.completed.then((_) => zoom.dispose());
  if (selected != null && context.mounted) onLocate?.call(selected);
  return current;
}

Widget _frame(
  int page,
  int count,
  ValueChanged<int> goTo,
  Widget child, {
  BuildContext? dialog,
  EpubIllustration? illustration,
}) {
  Widget arrow(bool next) => Align(
    alignment: next ? Alignment.centerRight : Alignment.centerLeft,
    child: IconButton.filled(
      tooltip: next ? '下一张' : '上一张',
      style: IconButton.styleFrom(backgroundColor: Colors.black54, foregroundColor: Colors.white),
      icon: Icon(next ? Icons.chevron_right_rounded : Icons.chevron_left_rounded),
      onPressed: () => goTo(page + (next ? 1 : -1)),
    ),
  );
  final viewer = Stack(
    fit: StackFit.expand,
    children: [
      child,
      if (isDesktop && page > 0) arrow(false),
      if (isDesktop && page + 1 < count) arrow(true),
      if (illustration != null && dialog != null)
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Colors.black87],
              ),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 32, 18, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${page + 1} / $count   ·   ${illustration.title}',
                            style: const TextStyle(color: Colors.white, shadows: _shadows),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (illustration.caption.isNotEmpty)
                            Text(
                              illustration.caption,
                              style: const TextStyle(color: Colors.white70, fontSize: 13),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    ),
                    if (illustration.chapter != null)
                      FilledButton.tonal(
                        onPressed: () => Navigator.pop(dialog, illustration),
                        child: const Text('查看原文'),
                      ),
                  ],
                ),
              ),
            ),
          ),
        )
      else if (count > 1)
        Positioned(bottom: 0, left: 0, right: 0, child: _GalleryNumber(page + 1, count, fullscreen: dialog != null)),
      if (dialog != null)
        Positioned(
          top: MediaQuery.paddingOf(dialog).top + 8,
          right: 12,
          child: IconButton(
            tooltip: '关闭',
            onPressed: () => Navigator.pop(dialog),
            icon: const Icon(Icons.close_rounded, color: Colors.white, shadows: _shadows),
          ),
        ),
    ],
  );
  return CallbackShortcuts(
    bindings: {
      if (page > 0) const SingleActivator(LogicalKeyboardKey.arrowLeft): () => goTo(page - 1),
      if (page + 1 < count) const SingleActivator(LogicalKeyboardKey.arrowRight): () => goTo(page + 1),
    },
    child: Focus(
      autofocus: true,
      child: dialog == null ? viewer : Material(type: MaterialType.transparency, child: viewer),
    ),
  );
}

class _GalleryNumber extends StatelessWidget {
  final int number;
  final int count;
  final bool fullscreen;

  const _GalleryNumber(this.number, this.count, {required this.fullscreen});

  @override
  Widget build(BuildContext context) {
    final large = fullscreen && MediaQuery.sizeOf(context).width >= 600;
    return IgnorePointer(
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.only(top: 24, bottom: 10),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.transparent, Colors.black45],
          ),
        ),
        child: ReaderStatusBar.galleryLabel(
          context,
          Text(
            '$number / $count',
            style: TextStyle(
              color: Colors.white,
              fontSize: large ? 14 : 12,
              fontFeatures: const [FontFeature.tabularFigures()],
              fontWeight: FontWeight.w600,
              shadows: _shadows,
            ),
          ),
        ),
      ),
    );
  }
}

class GlossaryGallery extends StatefulWidget {
  final GlossaryEntry entry;
  final Uint8List? Function(int) imageAt;
  const GlossaryGallery(this.entry, this.imageAt, {super.key});

  @override
  State<GlossaryGallery> createState() => _GlossaryGalleryState();
}

class _GlossaryGalleryState extends State<GlossaryGallery> {
  static const extent = 64.0;
  final pages = PageController(keepPage: false);
  final strip = ScrollController();
  int index = 0;
  int get count => widget.entry.images.length;

  @override
  void dispose() {
    pages.dispose();
    strip.dispose();
    super.dispose();
  }

  void showPage(int i) {
    if (MediaQuery.disableAnimationsOf(context)) {
      pages.jumpToPage(i);
    } else {
      pages.animateToPage(i, duration: UiMotion.enter, curve: Curves.easeOutCubic);
    }
  }

  void select(int i) {
    setState(() => index = i);
    final pos = strip.position;
    if (pos.maxScrollExtent == 0) return;
    final offset = ((i + .5) * extent - pos.viewportDimension / 2).clamp(0.0, pos.maxScrollExtent);
    if (MediaQuery.disableAnimationsOf(context)) {
      strip.jumpTo(offset);
    } else {
      strip.animateTo(offset, duration: UiMotion.standard, curve: Curves.easeOut);
    }
  }

  Future<void> enlarge() async {
    final selected = await showEpubImages(context, widget.imageAt, count: count, initial: index);
    if (mounted && selected != index) pages.jumpToPage(selected);
  }

  Widget preview(BuildContext context, int i) {
    final bytes = widget.imageAt(i);
    if (bytes == null) return _broken;
    final image = MemoryImage(bytes);
    final backdrop = Image(
      image: image,
      fit: BoxFit.cover,
      opacity: const AlwaysStoppedAnimation(.48),
      errorBuilder: (_, _, _) => const SizedBox.shrink(),
    );
    return GestureDetector(
      onTap: enlarge,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ImageFiltered(imageFilter: ImageFilter.blur(sigmaX: 16, sigmaY: 16), child: backdrop),
          Image(image: image, fit: BoxFit.contain, errorBuilder: (_, _, _) => _broken),
        ],
      ),
    );
  }

  Widget thumbnail(BuildContext context, int i) {
    final colors = Theme.of(context).colorScheme;
    final bytes = widget.imageAt(i);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: IconButton.outlined(
        tooltip: '第 ${i + 1} 张',
        iconSize: 48,
        isSelected: i == index,
        onPressed: () => showPage(i),
        style: IconButton.styleFrom(
          backgroundColor: Colors.transparent,
          padding: const EdgeInsets.all(4),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
          side: BorderSide(color: i == index ? colors.primary : colors.outlineVariant, width: i == index ? 2 : 1),
        ),
        icon: ClipRRect(
          borderRadius: BorderRadius.circular(9),
          child: bytes == null
              ? _broken
              : Image.memory(
                  bytes,
                  width: 48,
                  height: 48,
                  fit: BoxFit.cover,
                  cacheWidth: 160,
                  errorBuilder: (_, _, _) => _broken,
                ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final caption = widget.entry.images[index].caption;
    final height = MediaQuery.sizeOf(context).height;
    final main = PageView.builder(controller: pages, itemCount: count, onPageChanged: select, itemBuilder: preview);
    return Column(
      spacing: 10,
      children: [
        Container(
          height: (height * (isDesktop ? .36 : .25)).clamp(156.0, 330.0),
          decoration: BoxDecoration(color: colors.surfaceContainerHighest, borderRadius: BorderRadius.circular(16)),
          clipBehavior: Clip.antiAlias,
          child: _frame(index, count, showPage, main),
        ),
        if (caption.isNotEmpty)
          Text(
            caption,
            style: TextStyle(color: colors.onSurfaceVariant, fontSize: 13),
            textAlign: TextAlign.center,
          ),
        SizedBox(
          width: extent * count,
          height: 56,
          child: ListView.builder(
            controller: strip,
            scrollDirection: Axis.horizontal,
            itemExtent: extent,
            itemCount: count,
            itemBuilder: thumbnail,
          ),
        ),
      ],
    );
  }
}
