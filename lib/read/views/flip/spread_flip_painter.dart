import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

/// 两张跨页快照 AB、CD。A、D 铺底，B 和 C 是绕书脊转动的同一张纸。
class SpreadFlipPainter extends CustomPainter {
  final ui.Image before;
  final ui.Image after;
  final double progress;
  final double tilt;
  final Color shade;
  final ui.Image? backPaper;
  final List<Rect>? beforeBounds;
  final List<Rect>? afterBounds;

  SpreadFlipPainter({
    required this.before,
    required this.after,
    required this.progress,
    required this.tilt,
    required this.shade,
    this.backPaper,
    this.beforeBounds,
    this.afterBounds,
  });

  static final _identity = Matrix4.identity().storage;
  static const _steps = 64;

  @override
  void paint(Canvas canvas, Size size) {
    final spine = size.width / 2;
    final paint = Paint()..filterQuality = FilterQuality.low;
    final src = Rect.fromLTWH(0, 0, before.width.toDouble(), before.height.toDouble());
    if (progress == 0 || progress == 1) {
      canvas.drawImageRect(progress == 0 ? before : after, src, Offset.zero & size, paint);
      return;
    }

    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final half = src.width / 2;
    final left = Rect.fromLTWH(0, 0, spine, size.height);
    final right = left.translate(spine, 0);
    final front = beforeBounds?.last ?? right;
    final back = afterBounds?.first ?? left;
    // 过脊前露出右底页，过脊后收起左底页。漫画只裁边，不缩放底页或改变亮度。
    void base(ui.Image image, Rect source, Rect slot, Rect? clip) {
      canvas.save();
      if (clip != null) canvas.clipRect(clip);
      canvas.drawImageRect(image, source, slot, paint);
      canvas.restore();
    }

    // 只在过脊、投影最窄时过渡尺寸。两面等比取景，不拉伸图片。
    final t = ((progress - .4) * 5).clamp(0.0, 1.0);
    final sheet = Size.lerp(front.size, back.size, t * t * (3 - 2 * t))!;
    final w = sheet.width, h = sheet.height;
    final origin = Offset(spine, (size.height - h) / 2);

    final angle = math.pi * progress;
    final lift = math.sin(angle);
    final bend = lift * 1.52;
    final points = Float32List(4 * (_steps + 1));
    final uv = Float32List(points.length);
    final colors = Int32List(2 * (_steps + 1));
    double x = 0, z = 0;
    int fold = 0;
    // 等弧长采样。纸边先抬起，切线越过 90° 后开始露出背面。
    for (int i = 0; i <= _steps; i++) {
      final u = i / _steps;
      final theta = angle + bend * (u - .5);
      if (i > 0) {
        final mid = theta - bend / (2 * _steps);
        x += math.cos(mid) * w / _steps;
        z += math.sin(mid) * w / _steps;
        if (mid < math.pi / 2) fold = i;
      }
      final scale = 1 / (1 - z / (w * 9));
      final skew = z * tilt * .19;
      final j = 4 * i;
      points[j] = x * scale - skew;
      points[j + 1] = h * (1 - scale) / 2 - z * .025;
      points[j + 2] = x * scale + skew;
      points[j + 3] = points[j + 1] + h * scale;
      final shade = (255 - lift * (14 + 79 * (1 - math.cos(theta).abs()))).round();
      colors[2 * i] = colors[2 * i + 1] = 0xff000000 | (shade * 0x010101);
    }

    // 按实际网格边缘裁掉被纸张盖住的底页文字，平铺部分始终露出动态底纸。
    Path outline(int start, int end) => Path()
      ..addPolygon([
        for (int i = start; i <= end; i++) Offset(points[4 * i], points[4 * i + 1]),
        for (int i = end; i >= start; i--) Offset(points[4 * i + 2], points[4 * i + 3]),
      ], true);
    final epub = beforeBounds == null;
    final reverse = epub && fold < _steps ? outline(fold, _steps) : null;
    canvas.save();
    if (epub) {
      for (final area in [if (fold > 0) outline(0, fold), ?reverse]) {
        canvas.clipPath(
          Path()
            ..fillType = PathFillType.evenOdd
            ..addRect(Offset.zero & size)
            ..addPath(area, origin),
        );
      }
    }
    final beforeClip = beforeBounds == null ? null : Rect.lerp(beforeBounds!.first, back, math.max(0, progress * 2 - 1));
    base(before, Rect.fromLTWH(0, 0, half, src.height), left, beforeClip);
    final afterClip = afterBounds == null ? null : Rect.lerp(front, afterBounds!.last, math.min(1, progress * 2));
    base(after, Rect.fromLTWH(half, 0, half, src.height), right, afterClip);

    canvas.translate(origin.dx, origin.dy);
    final edge = points.length - 4;
    final top = Offset(points[edge], points[edge + 1]);
    final bottom = Offset(points[edge + 2], points[edge + 3]);
    final side = bottom - top;
    final shadowWidth = beforeBounds == null ? w * .32 : 14.0;
    final shadowNormal = Offset(side.dy, -side.dx) * (lift * shadowWidth / side.distance);
    final shadow = Paint()
      ..shader = ui.Gradient.linear(
        top - shadowNormal,
        top + shadowNormal,
        [shade.withValues(alpha: 0), shade.withValues(alpha: .38 * lift), shade.withValues(alpha: 0)],
        const [0, .5, 1],
      );
    canvas.drawRect(Rect.fromLTWH(-w, 0, 2 * w, h), shadow);

    canvas.restore();
    canvas.translate(origin.dx, origin.dy);

    void face(ui.Image image, Rect bounds, int start, int end, {bool reverse = false}) {
      if (start == end) return;
      final crop = Alignment.center.inscribe(applyBoxFit(BoxFit.cover, bounds.size, sheet).source, bounds);
      final sx = image.width / size.width, sy = image.height / size.height;
      for (int i = start; i <= end; i++) {
        final u = i / _steps;
        final j = i * 4;
        uv[j] = uv[j + 2] = (crop.left + crop.width * (reverse ? 1 - u : u)) * sx;
        uv[j + 1] = crop.top * sy;
        uv[j + 3] = crop.bottom * sy;
      }
      final mesh = ui.Vertices.raw(
        VertexMode.triangleStrip,
        Float32List.sublistView(points, 4 * start, 4 * (end + 1)),
        textureCoordinates: Float32List.sublistView(uv, 4 * start, 4 * (end + 1)),
        colors: Int32List.sublistView(colors, 2 * start, 2 * (end + 1)),
      );
      void draw(ui.Image texture, double opacity) {
        final shader = ui.ImageShader(texture, TileMode.clamp, TileMode.clamp, _identity, filterQuality: FilterQuality.low);
        canvas.drawVertices(
          mesh,
          BlendMode.modulate,
          Paint()
            ..shader = shader
            ..color = Color.fromRGBO(255, 255, 255, opacity),
        );
        shader.dispose();
      }

      // 纸背插画与正文共用网格，落下时过渡到仍在流动的底纸。
      if (reverse && backPaper != null) draw(backPaper!, math.min(1.0, lift * 2));
      draw(image, 1);
      mesh.dispose();
    }

    face(before, front, 0, fold);
    face(after, back, fold, _steps, reverse: true);
    canvas.drawLine(
      top,
      bottom,
      Paint()
        ..color = Color.fromRGBO(255, 244, 214, lift * .82)
        ..strokeWidth = 1.4,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(SpreadFlipPainter old) =>
      old.progress != progress ||
      old.tilt != tilt ||
      old.shade != shade ||
      old.backPaper != backPaper ||
      old.before != before ||
      old.after != after ||
      old.beforeBounds != beforeBounds ||
      old.afterBounds != afterBounds;
}
