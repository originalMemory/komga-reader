import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/read/views/flip/enums.dart';
import 'package:komga_reader/common/ui/book_theme.dart';
import 'package:komga_reader/read/views/epub_bg_view.dart' show BookFrameArt;

typedef PageFlipBounds = ({Rect front, Rect under, double travel});

/// 所有模式都按右页向左翻绘制。回翻时交换两页并反向播放。
class PageFlipPainter extends CustomPainter {
  final FlipAnimType type;
  final ui.Image front;
  final ui.Image under;
  final double progress;
  final double tilt;
  final double? middleY;
  final ColorScheme scheme;
  final Color paper;
  final ui.Image? backPaper;
  final BookTheme frame;
  final PageFlipBounds? imageBounds;
  bool get dark => scheme.brightness == Brightness.dark;

  PageFlipPainter({
    required this.type,
    required this.front,
    required this.under,
    required this.progress,
    required this.tilt,
    this.middleY,
    required this.scheme,
    required this.paper,
    this.backPaper,
    required this.frame,
    this.imageBounds,
  });

  final _paint = Paint()..filterQuality = FilterQuality.low;

  void _image(Canvas canvas, ui.Image page, Rect bounds, [Rect? source]) {
    canvas.drawImageRect(
      page,
      source ?? Rect.fromLTWH(0, 0, page.width.toDouble(), page.height.toDouble()),
      bounds,
      _paint,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.save();
    canvas.clipRect(bounds);
    if (progress == 0 || progress == 1) {
      _image(canvas, progress == 0 ? front : under, bounds);
    } else if (type == FlipAnimType.simulation) {
      final rect = imageBounds?.front ?? bounds;
      if (imageBounds case final pages?) {
        _drawUnderFold(canvas, bounds, pages);
        canvas.translate(rect.left, rect.top);
        canvas.clipRect(Offset.zero & rect.size);
      }
      _fold(canvas, rect.size, _source(front, rect, size));
    } else {
      final a = imageBounds?.front ?? bounds;
      final slide = type == FlipAnimType.slide;
      final travel = imageBounds?.travel ?? size.width;
      final edge = a.right - travel * progress;
      if (slide) {
        canvas.save();
        canvas.clipRect(imageBounds?.under ?? bounds);
        _image(canvas, under, bounds.translate(travel * (1 - progress), 0));
        canvas.restore();
      } else if (imageBounds != null) {
        _reveal(canvas, bounds);
      } else {
        // 透明正文只画露出的下页，移动的上页不能透出第二层文字。
        canvas.save();
        canvas.clipRect(Rect.fromLTRB(edge, 0, bounds.right, bounds.bottom));
        _image(canvas, under, bounds);
        canvas.restore();
      }
      canvas.clipRect(a);
      _image(canvas, front, bounds.translate(-travel * progress, 0));
      if (!slide) {
        final strip = Rect.fromLTWH(edge, a.top, 15, a.height);
        canvas.drawRect(
          strip,
          Paint()
            ..shader = ui.Gradient.linear(strip.topLeft, strip.topRight, [
              scheme.shadow.withValues(
                alpha: scheme.shadow.a * (progress * 8).clamp(0, 1) * ((1 - progress) * 8).clamp(0, 1),
              ),
              scheme.shadow.withValues(alpha: 0),
            ]),
        );
      }
    }
    canvas.restore();
  }

  // 前后页尺寸不同时，先从翻起的角展开右侧，过半再展开左侧。只裁剪，不拉伸或淡化底页。
  void _drawUnderFold(Canvas canvas, Rect viewport, PageFlipBounds pages) {
    final a = pages.front, b = pages.under;
    canvas.save();
    if (a != b) {
      final visible = Rect.lerp(a, b, progress)!;
      final left = ui.lerpDouble(a.left, b.left, math.max(0, progress * 2 - 1))!;
      final lag = tilt * (1 - progress) * a.height / a.width;
      double right(double t) => ui.lerpDouble(a.right, b.right, (2 * t).clamp(0.0, 1.0))!;
      canvas.clipPath(Path()
        ..moveTo(left, visible.top)
        ..lineTo(right(progress + math.min(0, lag)), visible.top)
        ..lineTo(right(progress - math.max(0, lag)), visible.bottom)
        ..lineTo(left, visible.bottom)
        ..close());
    }
    _image(canvas, under, viewport);
    canvas.restore();
  }

  void _reveal(Canvas canvas, Rect bounds) {
    if (imageBounds?.front != imageBounds?.under) _paint.color = Colors.white.withValues(alpha: (progress * 4).clamp(0, 1));
    _image(canvas, under, bounds);
    _paint.color = Colors.white;
  }

  Rect _source(ui.Image image, Rect rect, Size viewport) => Rect.fromLTRB(
    rect.left * image.width / viewport.width,
    rect.top * image.height / viewport.height,
    rect.right * image.width / viewport.width,
    rect.bottom * image.height / viewport.height,
  );

  void _fold(Canvas canvas, Size size, Rect source) {
    final bounds = Offset.zero & size;
    final w = size.width;
    final h = size.height;
    final sign = tilt < 0 ? -1.0 : 1.0;
    final corner = Offset(w, sign > 0 ? 0 : h);
    var e = w * progress;
    var s = tilt.abs() * (1 - progress);
    if (middleY case final y?) {
      // 以起手高度为支点，两端收平，让折痕始终贯穿纸张上下边。
      final pivot = (y - (imageBounds?.front.top ?? 0)).clamp(0.0, h);
      s *= 4 * e / h;
      e += s * (pivot - corner.dy).abs();
    }
    final normal = Offset(-1, sign * s);
    final n = normal / normal.distance;
    final hinge = corner + Offset(-e, 0);
    final bend = math.min(44.0, math.min(e * .42, (w - e) * .72));
    final seam = hinge + n * (bend / (2 * normal.distance));

    final lift = math.min(1.0, bend / 30);
    final cast = frame.shade(dark);
    final light = Color.lerp(frame.paper(false), paper, dark ? .28 : .08)!;
    final rim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeJoin = StrokeJoin.round
      ..color = light.withValues(alpha: .78 * lift);
    if (s == 0) {
      final left = w - 2 * e;
      if (left > 0) {
        canvas.save();
        canvas.clipRect(Rect.fromLTWH(0, 0, left, h));
        _image(canvas, front, bounds, source);
        canvas.restore();
        final strip = Rect.fromLTRB(left - 22 * lift, 0, left, h);
        _shade(canvas, strip, cast);
        canvas.drawLine(strip.topRight, strip.bottomRight, rim);
        canvas.clipRect(Rect.fromLTRB(left, 0, w, h));
      }
    } else {
      // 以固定角为原点，向内为正。折线 x + s*y = e，纸尖是固定角关于折线的镜像。
      final tip = corner + normal * (2 * e / normal.distanceSquared);
      final path = Path()..moveTo(hinge.dx - bend, hinge.dy);
      final b = Offset.lerp(hinge, tip, bend / e)!;
      path.quadraticBezierTo(hinge.dx, hinge.dy, b.dx, b.dy);
      path.lineTo(tip.dx, tip.dy);

      // 另一端的曲线完全在屏外时，只延长纸边，避免接近水平时求远处的交点。
      if (e > 2 * h * s) {
        path.relativeLineTo(4 * s * h, sign * 2 * h * (1 - s * s));
        path.lineTo(w, corner.dy + sign * 2 * h);
      } else {
        final side = corner + Offset(0, sign * e / s);
        final k = Offset.lerp(side, tip, bend / e)!;
        path.lineTo(k.dx, k.dy);
        path.quadraticBezierTo(side.dx, side.dy, w, side.dy + sign * bend / s);
      }
      final edge = Path.from(path);
      path.lineTo(corner.dx, corner.dy);
      path.close();
      canvas.save();
      canvas.clipPath(Path.from(path)..addRect(bounds)..fillType = PathFillType.evenOdd);
      _image(canvas, front, bounds, source);
      if (imageBounds == null) {
        canvas.drawShadow(path, cast.withValues(alpha: dark ? .92 : .65), 9 * lift, false);
      }
      canvas.restore();
      canvas.drawPath(edge, rim);
      canvas.clipPath(path);
    }

    if (imageBounds == null) _image(canvas, under, bounds);
    // 折线法向为 x 轴。负半轴是落在下页上的投影，正半轴是卷起的纸背。
    final angle = n.direction;
    canvas.translate(seam.dx, seam.dy);
    canvas.rotate(angle);
    final length = size.longestSide * 2;
    final radius = math.min(56.0, bend * 1.45);
    final shadowWidth = imageBounds == null ? radius * 1.55 : 14.0 * lift;
    _shade(canvas, Rect.fromLTRB(-shadowWidth, -length, 0, length), cast);

    final back = Rect.fromLTRB(0, -length, length, length);
    canvas.clipRect(back);
    canvas.drawColor(paper, BlendMode.srcOver);
    canvas.save();
    canvas.translate(-bend / normal.distance, 0);
    canvas.scale(-1, 1);
    canvas.rotate(-angle);
    canvas.translate(-seam.dx, -seam.dy);
    _paint.color = Colors.white.withValues(alpha: dark ? .32 : .38);
    if (backPaper case final background?) _image(canvas, background, bounds);
    _image(canvas, front, bounds, source);
    _paint.color = Colors.white;
    _endpaper(canvas, size);
    canvas.restore();

    final roll = Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        Offset(radius * 2.2, 0),
        [
          cast.withValues(alpha: dark ? .64 : .38),
          cast.withValues(alpha: dark ? .26 : .14),
          light.withValues(alpha: 0),
          light.withValues(alpha: dark ? .15 : .28),
          light.withValues(alpha: 0),
          cast.withValues(alpha: .075),
          cast.withValues(alpha: 0),
        ],
        [0, .045, .14, .29, .51, .78, 1],
      );
    canvas.drawRect(back, roll);
    canvas.drawRect(Rect.fromLTRB(0, -length, .8, length), Paint()..color = light.withValues(alpha: dark ? .25 : .56));
  }

  void _shade(Canvas canvas, Rect area, Color color) {
    final opacity = imageBounds != null ? .32 : (dark ? .85 : .50);
    final paint =
        Paint()
          ..shader = ui.Gradient.linear(
            area.centerLeft,
            area.centerRight,
            [
              color.withValues(alpha: 0),
              color.withValues(alpha: opacity * .15),
              color.withValues(alpha: opacity * .55),
              color.withValues(alpha: opacity),
            ],
            [0, .45, .88, 1],
          );
    canvas.drawRect(area, paint);
  }

  void _endpaper(Canvas canvas, Size size) {
    if (frame == BookTheme.seasons || frame == BookTheme.plain) return;
    final gold = switch (frame) {
      BookTheme.petal => Color(dark ? 0xffffb0c5 : 0xff963e5b),
      BookTheme.tide => Color(dark ? 0xff96d9fa : 0xff276e9b),
      BookTheme.folio => Color(dark ? 0xffeabb79 : 0xff90582a),
      _ => Color(dark ? 0xffebc58e : 0xffad7a3d),
    };
    final pen =
        Paint()
          ..style = PaintingStyle.stroke
          ..color = gold.withValues(alpha: .64)
          ..strokeWidth = .75;
    canvas.drawRect((Offset.zero & size).deflate(7), pen);
    canvas.drawRect((Offset.zero & size).deflate(10), pen..strokeWidth = .35);
    final scale = math.min(1.0, size.shortestSide / 380);
    canvas.translate(size.width, tilt <= 0 ? size.height : 0);
    canvas.scale(-scale, tilt <= 0 ? -scale : scale);
    frame.paintCorner(canvas, dark);
  }

  @override
  bool shouldRepaint(PageFlipPainter old) =>
      progress != old.progress ||
      tilt != old.tilt ||
      middleY != old.middleY ||
      type != old.type ||
      front != old.front ||
      under != old.under ||
      scheme != old.scheme ||
      frame != old.frame ||
      imageBounds != old.imageBounds ||
      backPaper != old.backPaper ||
      paper != old.paper;
}
