import 'dart:math' show max, min;
import 'dart:ui' as ui show Image;

import 'package:komga_reader/read/utils/manga_crop.dart';
import 'package:komga_reader/common/helper/book_title.dart';
import 'package:komga_reader/read/views/epub_bg_view.dart';
import 'package:komga_reader/read/pages/manga_navigation.dart';
import 'package:komga_reader/read/views/bookmark_ribbon.dart';
import 'package:komga_reader/common/ui/loading_view.dart';
import 'package:komga_reader/common/ui/error_view.dart';
import 'package:komga_reader/common/ui/title_bar.dart' show WindowCaption;
import 'package:extended_image/extended_image.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:komga_reader/common/extension/extension.dart';
import 'package:komga_reader/read/helper/reader_end.dart';
import 'package:komga_reader/common/platform_value.dart';
import 'package:komga_reader/common/ui/page_state.dart';
import 'package:adaptive_theme/adaptive_theme.dart';
import 'package:komga_reader/read/cubits/manga_reader_cubit.dart';
import 'package:komga_reader/read/pages/manga_reader_ui_settings_drawer.dart';
import 'package:komga_reader/read/views/flip/enums.dart';
import 'package:komga_reader/read/views/reader_menu.dart';
import 'package:komga_reader/read/models/manga_picture.dart';
import 'package:komga_reader/read/views/manga_picture_panel.dart';
import 'package:komga_reader/read/views/manga_zoom.dart';
import 'package:komga_reader/read/views/manga_strip.dart';
import 'package:komga_reader/read/views/flip/reader_flip_gesture.dart';

/// @author wuhb
/// @createdOn 2025/11/26
/// 漫画阅读页面
class MangaReaderPage extends StatefulWidget {
  const MangaReaderPage({super.key});

  @override
  State<MangaReaderPage> createState() => _MangaReaderPageState();

  static Widget create(MangaReaderExtra extra) {
    return BlocProvider(create: (_) => MangaReaderCubit(extra), child: const MangaReaderPage());
  }
}

class _MangaReaderPageState extends PageState<MangaReaderPage> {
  MangaReaderCubit get _cubit => context.read<MangaReaderCubit>();

  // 蒙层显示状态
  bool _showOverlay = false;
  bool _touchingError = false;
  final GlobalKey<ReaderFlipGestureState> _flipGestureKey = GlobalKey<ReaderFlipGestureState>();
  final _zoom = GlobalKey<MangaZoomState>();
  final _strip = GlobalKey<MangaStripState>();
  final _focusNode = FocusNode();
  late final ValueNotifier<MangaPicture> _picture;

  bool _initialFocusRequested = false;

  // 翻页动画相关
  DateTime? _lastWheelPageTurnAt;
  static const _wheelPageTurnCooldown = Duration(milliseconds: 350);
  late final _title = _cubit.book?.displayTitle ?? _cubit.bookName;
  late final _end = _cubit.book == null ? null : ReaderEnd(_cubit.book!, _cubit.incognito);

  @override
  void initState() {
    super.initState();
    final book = _cubit.book;
    _picture = ValueNotifier(book == null ? MangaPicture(const {}) : MangaPicture.load(book.seriesId));
  }

  /// 切换蒙层显示状态
  void _closeOverlay() => setState(() => _showOverlay = false);

  void _jumpToPage(int page) {
    if (_strip.currentState case final strip?) {
      strip.jumpToPage(page);
    } else {
      _cubit.switchToPage(page);
    }
  }

  void _showNavigation() => MangaNavigation.show(context, _cubit, _jumpToPage);

  void _showInterfaceSettings() {
    MangaReaderUiSettingsDrawer.show(context, end: _end, reader: _cubit, onPageModeChanged: _setPageMode);
  }

  void _setPageMode(PageMode mode) {
    _manualPageMode = _tabletOrientation != null;
    _cubit.setPageMode(mode, save: !_manualPageMode);
  }

  void _handleNextPageOverflow() {
    _cubit.confirmBookEnd();
    _end?.show(context);
  }

  void _handleWheelPageTurn(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) return;
    final dy = event.scrollDelta.dy;
    if (dy == 0) return;
    if (HardwareKeyboard.instance.isControlPressed) {
      _zoom.currentState?.zoomWheel(event.localPosition, dy);
      return;
    }
    if (_zoom.currentState?.zoomed == true) return;
    final now = DateTime.now();
    if (_lastWheelPageTurnAt != null && now.difference(_lastWheelPageTurnAt!) < _wheelPageTurnCooldown) {
      return;
    }
    _lastWheelPageTurnAt = now;
    if (dy > 0) {
      _flipGestureKey.currentState?.startNextPageAnim();
    } else {
      _flipGestureKey.currentState?.startPrevPageAnim();
    }
  }

  // 一个阅读会话只保留每页的边界。null 表示当前页已开始检测。
  late final _crops = _cubit.state.pages.crops;
  final _failedPages = <int>{};

  Future<void> _measureCrop(int index, ui.Image image) async {
    if (_crops.containsKey(index)) return;
    _crops[index] = null;
    final size = Size(image.width.toDouble(), image.height.toDouble());
    final rect = await detectMargins(image).onError((_, _) {
      return Offset.zero & size;
    });
    _failedPages.remove(index);
    _crops[index] = (rect: rect, size: size);
    if (mounted && _cubit.state.trimMargins) setState(() {});
  }

  // 双页采用相同的上下裁切比例，避免跨中缝的线条错位。
  Rect? _cropAt(int index, int other) {
    final page = _crops[index];
    if (page == null || index == other) return page?.rect;
    final pair = _crops[other];
    if (pair == null) return _failedPages.contains(other) ? page.rect : null;
    if (page.rect.size == page.size) return page.rect;
    final ratio = page.size.height / pair.size.height;
    return Rect.fromLTRB(
      page.rect.left,
      min(page.rect.top, pair.rect.top * ratio),
      page.rect.right,
      max(page.rect.bottom, pair.rect.bottom * ratio),
    );
  }

  Widget _buildImage(
    int index, {
    required Rect? crop,
    required double maxWidth,
    required double maxHeight,
    required Alignment alignment,
    required ValueChanged<Size> onImageSize,
  }) {
    final trim = !_cubit.state.continuous && _cubit.state.trimMargins;
    final loading = SizedBox(width: maxWidth, height: maxHeight, child: const FittedBox(fit: BoxFit.scaleDown, child: PageLoadingView()));
    return SizedBox(
      width: maxWidth,
      height: maxHeight,
      child: FittedBox(
        fit: BoxFit.contain,
        alignment: alignment,
        child: ExtendedImage(
          image: _cubit.state.pages.images[index],
          enableLoadState: true,
          loadStateChanged: (state) {
            switch (state.extendedImageLoadState) {
              case LoadState.loading:
                return loading;
              case LoadState.completed:
                final image = state.extendedImageInfo!.image;
                if (trim && crop == null) {
                  _measureCrop(index, image);
                  return loading;
                }
                final size = Size(image.width.toDouble(), image.height.toDouble());
                onImageSize(crop?.size ?? size);
                Widget child = state.completedWidget;
                if (crop != null && crop.size != size) {
                  child = SizedBox.fromSize(
                    size: crop.size,
                    child: Stack(
                      children: [Positioned(left: -crop.left, top: -crop.top, child: child)],
                    ),
                  );
                }
                return ValueListenableBuilder(
                  valueListenable: _picture,
                  child: child,
                  builder: (_, picture, image) {
                    final filter = picture.filter;
                    return filter == null ? image! : ColorFiltered(colorFilter: filter, child: image);
                  },
                );
              case LoadState.failed:
                // 图片状态在 build 中回调，下一帧让已就绪的另一页单独显示。
                if (trim && _failedPages.add(index)) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) setState(() {});
                  });
                }
                return SizedBox(
                  width: maxWidth,
                  height: maxHeight,
                  child: Listener(
                    onPointerDown: (_) => _touchingError = true,
                    onPointerUp: (_) => _touchingError = false,
                    onPointerCancel: (_) => _touchingError = false,
                    child: FittedBox(fit: BoxFit.scaleDown, child: CommonErrorView(onTap: state.reLoadImage)),
                  ),
                );
            }
          },
        ),
      ),
    );
  }

  Orientation? _tabletOrientation;
  bool _manualPageMode = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final size = MediaQuery.sizeOf(context);
    final orientation = isTablet(size) ? MediaQuery.orientationOf(context) : null;
    if (_tabletOrientation == orientation) return;
    _tabletOrientation = orientation;
    if (_manualPageMode) return;
    _cubit.setPageMode(orientation == Orientation.landscape ? PageMode.double : PageMode.single, save: false);
  }

  @override
  void dispose() {
    _picture.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (fixedNightMode, spread) = context.select(
      (MangaReaderCubit reader) => (reader.state.fixedNightMode, reader.state.visiblePages == 2),
    );
    final theme = fixedNightMode ? AdaptiveTheme.of(context).darkTheme : Theme.of(context);
    return Theme(
      data: theme,
      child: Scaffold(
        backgroundColor: theme.colorScheme.surface,
        body: Stack(
          fit: StackFit.expand,
          children: [
            TickerMode(
              enabled: !_showOverlay,
              child: RepaintBoundary(
                child: MangaPaper(spread: spread, captionHeight: WindowCaption.enabled ? WindowCaption.height : 0),
              ),
            ),
            WindowCaption.wrap(
              BlocBuilder<MangaReaderCubit, MangaReaderLoaded>(builder: _buildContent),
              bookTitle: _title,
              manga: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, MangaReaderLoaded state) {
    if (isDesktop && !_initialFocusRequested) {
      _initialFocusRequested = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focusNode.requestFocus();
      });
    }
    final viewport = MediaQuery.sizeOf(context);
    final curPage = state.page;
    final saved = _cubit.currentBookmark != null;
    final spread = state.pageMode == PageMode.double;

    final safe = MediaQuery.paddingOf(context);
    // 手机以整个视口适配原图，页码仍按原来的安全边距叠放。
    final phone = !isLargeScreen(viewport);
    final footerInset = max(10.0, max(safe.left, safe.right));
    final horizontal = phone ? 0.0 : footerInset;
    final vertical = phone ? 0.0 : max(5.0, max(safe.top, safe.bottom));
    final scaler = MediaQuery.textScalerOf(context);
    final labelHeight = scaler.scale(15) + 12;
    final minSide = scaler.scale(90) + 42;
    final usableWidth = max(0.0, viewport.width - horizontal * 2);

    // 按每一屏实际图片比例留白，独占一屏的图片始终居中。
    ({int count, double width, double side, double inset, List<Rect?>? crops}) layoutAt(int start) {
      final count = state.rangeAt(start).end - start;
      final width = usableWidth / count;
      final height = viewport.height - 2 * vertical;
      final crops = state.trimMargins
          ? [for (var i = 0; i < count; i++) _cropAt(start + i, start + count - 1 - i)]
          : null;
      double? aspect;
      var trimmed = false;
      for (var i = 0; i < count; i++) {
        final page = state.pages.info[start + i];
        final crop = crops?[i];
        if (crop == null && (page.height <= 0 || page.width <= 0)) {
          aspect = null;
          break;
        }
        if (crop != null && crop.size != _crops[start + i]?.size) trimmed = true;
        aspect = max(aspect ?? 0.0, crop?.size.aspectRatio ?? page.width / page.height);
      }
      var side = aspect == null ? 0.0 : (width - height * aspect) / (count == 2 ? 1 : 2);
      if (phone) side -= footerInset;
      if (side < minSide) side = 0;
      var inset = phone || side > 0 ? vertical : max(vertical, safe.bottom + labelHeight + 6);
      if (trimmed && count == 2 && aspect != null) {
        inset = max(inset, (viewport.height - width / aspect) / 2);
      }
      return (count: count, width: width, side: side, inset: inset, crops: crops);
    }

    late final currentLayout = layoutAt(state.spreadStart);
    Widget buildReader() {
      final bounds = <GlobalKey, List<Rect>>{};

      Widget page(GlobalKey key, int start) {
        if (start < 0 || start >= state.pages.length) return const SizedBox.shrink();
        final (:count, :width, :inset, :crops, side: _) = start == state.spreadStart ? currentLayout : layoutAt(start);
        final contentHeight = max(0.0, viewport.height - 2 * inset);
        final rects = bounds[key] = List.filled(count, Rect.zero);
        final images = <Widget>[];
        for (var i = 0; i < count; i++) {
          final offset = state.rtl ? count - 1 - i : i;
          final alignment = count == 1
              ? Alignment.center
              : i == 0
              ? Alignment.centerRight
              : Alignment.centerLeft;
          final slot = Rect.fromLTWH(horizontal + i * width, inset, width, contentHeight);
          images.add(
            _buildImage(
              start + offset,
              crop: crops?[offset],
              maxWidth: width,
              maxHeight: contentHeight,
              alignment: alignment,
              onImageSize: (size) {
                final fitted = applyBoxFit(BoxFit.contain, size, slot.size);
                rects[i] = alignment.inscribe(fitted.destination, slot);
              },
            ),
          );
        }
        return RepaintBoundary(
          key: key,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontal, vertical: inset),
            child: Row(children: images),
          ),
        );
      }

      return ReaderFlipGesture(
        trackTurn: _cubit.trackTurn,
        key: _flipGestureKey,
        spread: spread,
        rtl: state.rtl,
        imageBounds: bounds,
        intercept: () => _touchingError || _zoom.currentState?.zoomed == true,
        buildBooks: (prev, current, next) {
          final visible = page(current, state.spreadStart);
          return [
            page(prev, state.previous).positioned(top: viewport.height, left: 0, right: 0),
            page(next, state.spreadEnd).positioned(top: viewport.height, left: 0, right: 0),
            MangaZoom(
              key: _zoom,
              page: state.spreadStart,
              showMenu: () => setState(() => _showOverlay = true),
              viewport: viewport,
              bounds: bounds[current]!,
              child: visible,
            ),
          ];
        },
        flipType: state.flipType,
        isShowingOverlay: _showOverlay,
        canSwitchToNextPage: () => !_cubit.isAtEnd,
        onNextPageOverflow: _handleNextPageOverflow,
        switchToNextPage: _cubit.switchToNextPage,
        switchToPrevPage: _cubit.switchToPrevPage,
      );
    }

    final content = Stack(
      children: [
        if (state.continuous)
          Positioned.fill(
            child: LayoutBuilder(
              builder: (_, constraints) => MangaStrip(
                key: _strip,
                reader: _cubit,
                viewport: constraints.biggest,
                width: MangaReaderLoaded.stripWidthFor(state.stripWidth, constraints.maxWidth),
                showMenu: () => setState(() => _showOverlay = true),
                onEnd: _handleNextPageOverflow,
                image: (index, slot, onSize) => _buildImage(
                  index,
                  crop: null,
                  maxWidth: slot.width,
                  maxHeight: slot.height,
                  alignment: Alignment.center,
                  onImageSize: onSize,
                ),
              ),
            ),
          )
        else
          buildReader(),
        if (!_showOverlay && state.continuous)
          Positioned(
            bottom: safe.bottom + 6,
            right: footerInset,
            child: Material(
              color: Colors.black54,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: _showNavigation,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  child: Text('${curPage + 1} / ${state.pages.length}', style: const TextStyle(color: Colors.white, fontSize: 12)),
                ),
              ),
            ),
          )
        else if (!_showOverlay)
          Positioned(
            left: footerInset,
            right: footerInset,
            bottom: safe.bottom + 6,
            height: labelHeight,
            child: ReaderStatusBar.manga(
              title: _title,
              page: state.visiblePages == 2
                  ? '${state.spreadStart + 1}–${state.spreadEnd} / ${state.pages.length}'
                  : '${curPage + 1} / ${state.pages.length}',
              sideWidth: currentLayout.side,
              onOpenContents: _showNavigation,
            ),
          ),
        if (saved) BookmarkRibbon.onPage(MediaQuery.paddingOf(context).top),
        if (_showOverlay)
          ReaderMenu(
            onClose: _closeOverlay,
            titleAt: (_) => _cubit.book?.seriesTitle ?? '',
            bookTitle: _title,
            index: curPage,
            count: state.pages.length,
            onChanged: _jumpToPage,
            continuous: state.continuous,
            reverseProgress: state.rtl,
            estimate: _cubit.book == null ? null : (
              speed: _cubit.readingSpeed,
              remaining: (index) => state.pages.length - state.rangeAt(index).start,
            ),
            bookmark: _cubit.incognito ? null : (
              saved ? Icons.bookmark_rounded : Icons.bookmark_add_outlined,
              saved ? '删除书签' : '添加书签',
              _cubit.toggleBookmark,
            ),
            tools: [
              (Icons.view_module_outlined, '导航', _showNavigation),
              (Icons.tonality_rounded, '画面', () => MangaPicturePanel.show(context, _picture, _cubit.book?.seriesId)),
              (Icons.tune_rounded, '界面', _showInterfaceSettings),
            ],
            showThemeToggle: !state.fixedNightMode,
          ),
      ],
    );

    if (isDesktop) {
      return Listener(
        onPointerSignal: _showOverlay || state.continuous ? null : _handleWheelPageTurn,
        child: Focus(
          focusNode: _focusNode,
          autofocus: true,
          onKeyEvent: (node, event) {
            if (event is KeyDownEvent) {
              if (_showOverlay) {
                if (event.logicalKey != LogicalKeyboardKey.escape) return KeyEventResult.ignored;
                _closeOverlay();
                return KeyEventResult.handled;
              }
              if (_zoom.currentState?.zoomed == true) {
                if (event.logicalKey != LogicalKeyboardKey.escape) return KeyEventResult.ignored;
                _zoom.currentState!.reset();
                return KeyEventResult.handled;
              }
              final left = event.logicalKey == LogicalKeyboardKey.arrowLeft;
              final right = event.logicalKey == LogicalKeyboardKey.arrowRight;
              if (state.continuous) {
                final up = left || event.logicalKey == LogicalKeyboardKey.arrowUp || event.logicalKey == LogicalKeyboardKey.pageUp;
                final down = right || event.logicalKey == LogicalKeyboardKey.arrowDown ||
                    event.logicalKey == LogicalKeyboardKey.pageDown || event.logicalKey == LogicalKeyboardKey.space;
                if (!up && !down) return KeyEventResult.ignored;
                _strip.currentState!.step(down);
                return KeyEventResult.handled;
              }
              if ((state.rtl ? right : left) || event.logicalKey == LogicalKeyboardKey.pageUp) {
                _flipGestureKey.currentState?.startPrevPageAnim();
                return KeyEventResult.handled;
              } else if ((state.rtl ? left : right) || event.logicalKey == LogicalKeyboardKey.pageDown) {
                _flipGestureKey.currentState?.startNextPageAnim();
                return KeyEventResult.handled;
              } else if (event.logicalKey == LogicalKeyboardKey.space) {
                _setPageMode(state.pageMode == PageMode.single ? PageMode.double : PageMode.single);
                return KeyEventResult.handled;
              }
            }
            return KeyEventResult.ignored;
          },
          child: content,
        ),
      );
    }
    return content;
  }

  @override
  void onAppPaused() {
    super.onAppPaused();
    _cubit.onAppPaused();
  }

  @override
  void onAppResumed() {
    super.onAppResumed();
    _cubit.onAppResumed();
  }
}
