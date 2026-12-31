import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/common/ui/ui_motion.dart';
import 'package:komga_reader/read/views/flip/reader_flip_gesture.dart';

class MangaZoom extends StatefulWidget {
  final Widget child;
  final VoidCallback showMenu;
  final int page;
  final Size viewport;
  final List<Rect> bounds;

  const MangaZoom({
    super.key,
    required this.page,
    required this.viewport,
    required this.bounds,
    required this.showMenu,
    required this.child,
  });

  @override
  State<MangaZoom> createState() => MangaZoomState();
}

// InteractiveViewer 的子组件包含留白，缩放和平移要按实际图片范围限制。
class _PageTransform extends TransformationController {
  late Size viewport;
  late List<Rect> bounds;

  @override
  set value(Matrix4 next) {
    final scale = next.getMaxScaleOnAxis();
    if (scale > 1 && bounds.every((rect) => !rect.isEmpty)) {
      final page = bounds.first.expandToInclude(bounds.last);
      double limit(double offset, double start, double end, double extent) {
        final min = extent - end * scale;
        final max = -start * scale;
        return min > max ? (min + max) / 2 : offset.clamp(min, max);
      }

      next.setTranslationRaw(
        limit(next.storage[12], page.left, page.right, viewport.width),
        limit(next.storage[13], page.top, page.bottom, viewport.height),
        0,
      );
    }
    super.value = next;
  }
}

class MangaZoomState extends State<MangaZoom> with SingleTickerProviderStateMixin {
  final _transform = _PageTransform();
  final _tween = Matrix4Tween();
  late final AnimationController _animation = AnimationController(
    vsync: this,
    duration: UiMotion.standard,
  )..addListener(() => _transform.value = _tween.transform(Curves.easeOutCubic.transform(_animation.value)));
  late Offset _doubleTap;

  bool get zoomed => _transform.value.getMaxScaleOnAxis() > 1.001 || _animation.isAnimating;

  @override
  void didUpdateWidget(MangaZoom oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (zoomed && (widget.page != oldWidget.page || widget.viewport != oldWidget.viewport)) reset();
  }

  @override
  void dispose() {
    _animation.dispose();
    _transform.dispose();
    super.dispose();
  }

  void reset() {
    _animation.stop();
    _transform.value = Matrix4.identity();
  }

  Matrix4 _at(Offset point, double scale) {
    if (scale == 1) return Matrix4.identity();
    final offset = point - _transform.toScene(point) * scale;
    return Matrix4.identity()
      ..translateByDouble(offset.dx, offset.dy, 0, 1)
      ..scaleByDouble(scale, scale, 1, 1);
  }

  void zoomWheel(Offset point, double delta) {
    _animation.stop();
    final scale = _transform.value.getMaxScaleOnAxis() * math.exp(-delta / 450);
    _transform.value = _at(point, scale.clamp(1.0, 5.0));
  }

  @override
  Widget build(BuildContext context) {
    _transform
      ..viewport = widget.viewport
      ..bounds = widget.bounds;
    return InteractiveViewer(
      transformationController: _transform,
      minScale: 1,
      maxScale: 5,
      // 普通滚轮仍由阅读页翻页，只让 Ctrl + 滚轮改变倍率。
      scaleFactor: double.infinity,
      onInteractionStart: (_) => _animation.stop(),
      child: Stack(
        children: [
          widget.child,
          ValueListenableBuilder(
            valueListenable: _transform,
            builder: (context, matrix, _) {
              final enlarged = matrix.getMaxScaleOnAxis() > 1.001;
              final area = enlarged ? Offset.zero & widget.viewport : ReaderFlipGesture.centerRect(widget.viewport);
              return Positioned.fromRect(
                rect: area,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: enlarged ? null : widget.showMenu,
                  onDoubleTapDown: (tap) => _doubleTap = area.topLeft + tap.localPosition,
                  onDoubleTap: () {
                    _tween.begin = _transform.value;
                    _tween.end = enlarged ? Matrix4.identity() : _at(_doubleTap, 2.5);
                    if (MediaQuery.disableAnimationsOf(context)) {
                      _animation.value = 1;
                    } else {
                      _animation.forward(from: 0);
                    }
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
