part of 'epub_bg_view.dart';

// 装帧只占纸页外的窄边。两页在书脊处收拢，外侧的纸叠向书衣散开。
Path _silkSheet(Size size, bool spread, double depth) {
  final w = size.width, h = size.height;
  final x = 32 - 14 * depth, y = 23 - 9 * depth, bottom = h - 26 + 11 * depth;
  final mid = w / 2, reach = math.min(136.0, (mid - x) * .8);
  final rise = spread ? 1 - depth : 0.0;
  final path = Path()..moveTo(x + 5, y);
  if (spread) {
    path
      ..cubicTo(mid - reach, y - 1, mid - reach * .38, y - 10 * rise, mid, y + 4 + 9 * rise)
      ..cubicTo(mid + reach * .38, y - 10 * rise, mid + reach, y - 1, w - x - 5, y);
  } else {
    path.lineTo(w - x - 5, y);
  }
  path
    ..quadraticBezierTo(w - x, y, w - x, y + 5)
    ..quadraticBezierTo(w - x + 1.2 * rise, h * .48, w - x, bottom - 5)
    ..quadraticBezierTo(w - x, bottom, w - x - 5, bottom);
  if (spread) {
    path
      ..cubicTo(mid + reach, bottom - 2, mid + reach * .35, bottom - 9 * rise, mid, bottom + 4 + 8 * rise)
      ..cubicTo(mid - reach * .35, bottom - 9 * rise, mid - reach, bottom - 2, x + 5, bottom);
  } else {
    path.lineTo(x + 5, bottom);
  }
  return path
    ..quadraticBezierTo(x, bottom, x, bottom - 5)
    ..quadraticBezierTo(x - 1.2 * rise, h * .52, x, y + 5)
    ..quadraticBezierTo(x, y, x + 5, y)
    ..close();
}

void _silkThreads(Canvas canvas, Rect rect, {bool caption = false}) {
  final paint = Paint()..style = PaintingStyle.stroke;
  final w = rect.width, h = rect.height;
  // 短丝沿经纬方向错开，避免平铺小格在缩放时出现摩尔纹。
  final rng = math.Random(68);
  for (int i = 0; i < 2; i++) {
    final threads = Path();
    for (int j = 0; j < (w + h) * .85; j++) {
      final horizontal = rng.nextDouble() * (w + h) < w;
      final side = rng.nextBool();
      final a = rng.nextDouble() * 18;
      final x = horizontal
          ? rng.nextDouble() * w
          : side
          ? a
          : w - a;
      final y = horizontal ? (side ? a : h - a) : rng.nextDouble() * h;
      final length = 3 + rng.nextDouble() * 23;
      threads
        ..moveTo(x, y)
        ..relativeLineTo(horizontal ? length : .32, horizontal ? .32 : length);
    }
    canvas.drawPath(
      threads,
      paint
        ..strokeWidth = .55
        ..color = i == 0 ? Color(caption ? 0x13ffebbe : 0x34bbddcb) : Color(caption ? 0x18041c20 : 0x38041c20),
    );
  }
}

void _silkCover(Canvas canvas, Rect rect, bool dark) {
  _silkThreads(canvas, rect);
  final gold = Color(dark ? 0xffb4905b : 0xffefd398);
  final paint = Paint()..style = PaintingStyle.stroke;
  final w = rect.width, h = rect.height;
  void rim(double inset, double width, Color color) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(inset), Radius.circular(13 - inset)),
      paint
        ..strokeWidth = width
        ..color = color,
    );
  }

  rim(1.3, 2, const Color(0x94041620));
  rim(3, .9, const Color(0x6698b6aa));
  rim(7, .8, gold.withAlpha(172));
  for (final right in [false, true]) {
    for (final bottom in [false, true]) {
      canvas.save();
      canvas.translate(right ? w : 0, bottom ? h : 0);
      canvas.scale(right ? -1 : 1, bottom ? -1 : 1);
      _silkCorner(canvas, paint..color = gold.withAlpha(211));
      canvas.restore();
    }
  }
}

void _silkCorner(Canvas canvas, Paint paint) {
  // 如意纹压在包角上，沿两条书缘各延伸一小段。
  final cloud = Path()
    ..moveTo(8, 37)
    ..quadraticBezierTo(9, 26, 14, 23)
    ..cubicTo(19, 18, 11, 15, 11, 20)
    ..cubicTo(10, 24, 20, 20, 16, 12)
    ..quadraticBezierTo(11, 6, 7, 11);
  canvas.drawPath(cloud, paint);
  canvas.rotate(math.pi / 2);
  canvas.scale(1, -1);
  canvas.drawPath(cloud, paint);
}

// 窗口栏下沿与书封上沿共用同一颜色，书页和翻页快照仍从窗口栏下方开始。
class CoverCaptionPainter extends CustomPainter {
  final BookTheme frame;
  final bool dark;
  const CoverCaptionPainter(this.frame, this.dark);

  static const ruleColor = Color(0x99deb979);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final cover = frame.coverColors(dark);
    final gradient = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [cover[1], cover.first]);
    canvas.drawRect(rect, Paint()..shader = gradient.createShader(rect));
    if (frame == BookTheme.seasons || frame == BookTheme.folio || frame == BookTheme.lantern) {
      canvas.save();
      canvas.clipRect(rect);
      _silkThreads(canvas, rect, caption: true);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(CoverCaptionPainter old) => old.frame != frame || old.dark != dark;
}

/// 只在纸面上方画装帧。书缘、护角和中缝使用逻辑像素，不随窗口拉伸。
class _EpubFramePainter extends CustomPainter {
  final BookTheme frame;
  final bool dark;
  final bool spread;

  const _EpubFramePainter(this.frame, this.dark, this.spread);

  bool get gilt => frame == BookTheme.orrery;

  static const imageInsets = EdgeInsets.fromLTRB(43, 32, 43, 34);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.shortestSide < 160) return;
    if (frame == BookTheme.plain) {
      if (spread) {
        final x = size.width / 2;
        canvas.drawLine(Offset(x, 16), Offset(x, size.height - 16), Paint()..color = frame.ink(dark).withAlpha(60));
      }
      return;
    }
    final w = size.width;
    final h = size.height;
    final mid = w / 2;
    final rect = Offset.zero & size;
    final cloth = frame == BookTheme.seasons;
    final edge = cloth ? 32.0 : 28.0;
    final paint = Paint();

    // 从纸面向外逐层展开，书脊上下的弧度逐渐减小。
    Path sheet(double depth) {
      if (cloth) return _silkSheet(size, spread, depth);
      final x = edge - depth * 15;
      final y = 17 - depth * 5;
      final bottom = h - 21 + depth * 9;
      const r = 8.0;
      final path = Path()..moveTo(x + r, y);
      if (spread) {
        path
          ..lineTo(mid - 85, y)
          ..cubicTo(mid - 36, y - 3, mid - 14, y, mid, y + 10)
          ..cubicTo(mid + 14, y, mid + 36, y - 3, mid + 85, y);
      }
      path
        ..lineTo(w - x - r, y)
        ..quadraticBezierTo(w - x, y, w - x, y + r)
        ..lineTo(w - x, bottom - r)
        ..quadraticBezierTo(w - x, bottom, w - x - r, bottom);
      if (spread) {
        final fold = bottom + 9 - 7 * depth;
        path
          ..lineTo(mid + 85, bottom)
          ..cubicTo(mid + 36, bottom - 3, mid + 12, bottom, mid, fold)
          ..cubicTo(mid - 12, bottom, mid - 36, bottom - 3, mid - 85, bottom);
      }
      return path
        ..lineTo(x + r, bottom)
        ..quadraticBezierTo(x, bottom, x, bottom - r)
        ..lineTo(x, y + r)
        ..quadraticBezierTo(x, y, x + r, y)
        ..close();
    }

    final page = sheet(0);
    final outside = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(rect)
      ..addPath(page, Offset.zero);
    canvas.save();
    canvas.clipPath(outside);
    final cover = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: frame.coverColors(dark));
    canvas.drawRect(rect, paint..shader = cover.createShader(rect));
    paint
      ..shader = null
      ..style = PaintingStyle.stroke
      ..strokeWidth = .8
      ..color = CoverCaptionPainter.ruleColor;

    final shade = frame.shade(dark);
    if (cloth) {
      _silkCover(canvas, rect, dark);
      // 书口各层的宽度与明度稍有不同，层间露出纸纤维的暖色。
      final stock = dark ? const Color(0xff465055) : const Color(0xfff7e8c8);
      final crease = dark ? const Color(0xff0d181b) : const Color(0xff947c57);
      final base = sheet(1);
      canvas.drawShadow(base, Colors.black, 4, false);
      for (final d in const [1.0, .86, .69, .61, .42, .26, .17, .08]) {
        final layer = sheet(d);
        canvas.drawPath(layer, Paint()..color = Color.lerp(stock, crease, .08 + .44 * d)!);
        canvas.drawPath(
          layer,
          paint
            ..strokeWidth = .62
            ..color = crease.withAlpha(166),
        );
      }
    } else {
      canvas.drawRRect(RRect.fromRectAndRadius(rect.deflate(4), const Radius.circular(8)), paint);
      if (frame == BookTheme.lantern) _silkThreads(canvas, rect);
      if (gilt || frame == BookTheme.folio || frame == BookTheme.lantern) canvas.drawRect(rect.deflate(8), paint);
      const layers = 10;
      final paper = Color.lerp(frame.paper(dark), dark ? Colors.white : shade, dark ? .3 : .08)!;
      final line = Color.lerp(paper, shade, dark ? .82 : .52)!;
      canvas.drawPath(sheet(1), Paint()..color = paper);
      paint.color = line;
      for (var i = layers; i > 0; i--) {
        paint.strokeWidth = i.isEven ? .65 : .4;
        canvas.drawPath(sheet(i / layers), paint);
      }
    }
    canvas.restore();

    canvas.save();
    canvas.clipPath(page);
    paint.style = PaintingStyle.fill;
    for (final right in [false, true]) {
      final rim = Rect.fromLTWH(right ? w - edge - 34 : edge, 0, 34, h);
      paint.shader = LinearGradient(
        begin: right ? Alignment.centerRight : Alignment.centerLeft,
        end: right ? Alignment.centerLeft : Alignment.centerRight,
        colors: [
          shade.withValues(alpha: cloth ? .2 : .36),
          Colors.white.withValues(alpha: dark ? .04 : .15),
          Colors.transparent,
        ],
        stops: const [0, .28, 1],
      ).createShader(rim);
      canvas.drawRect(rim, paint);
    }
    if (spread) {
      final spine = Rect.fromCenter(center: rect.center, width: cloth ? 148 : 92, height: h);
      paint.shader =
          (cloth
                  ? LinearGradient(
                      colors: [
                        Colors.transparent,
                        Colors.white.withValues(alpha: dark ? .045 : .18),
                        shade.withValues(alpha: .08),
                        shade.withValues(alpha: .34),
                        shade.withValues(alpha: .72),
                        shade.withValues(alpha: .24),
                        Colors.white.withValues(alpha: dark ? .055 : .24),
                        Colors.transparent,
                      ],
                      stops: const [0, .19, .35, .475, .5, .54, .74, 1],
                    )
                  : LinearGradient(
                      colors: [
                        for (final alpha in const [0.0, .11, .32, .82, .48, .2, 0.0]) shade.withValues(alpha: alpha),
                      ],
                      stops: const [0, .31, .45, .5, .52, .64, 1],
                    ))
              .createShader(spine);
      canvas.drawRect(spine, paint);
    }
    canvas.restore();
    canvas.drawPath(
      page,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = Colors.white.withValues(alpha: dark ? .25 : .7),
    );
    if (cloth) return;
    if (gilt) {
      _paintGold(canvas, size);
    } else {
      final border = Paint()
        ..style = PaintingStyle.stroke
        ..color = switch (frame) {
          BookTheme.lantern => frame.ink(dark).withAlpha(120),
          BookTheme.jade => const Color(0x80669b92),
          BookTheme.tide => const Color(0x805397bd),
          BookTheme.folio => Color(dark ? 0xaad6a263 : 0x99885229),
          _ => const Color(0x90c97c91),
        };
      final inset = Rect.fromLTRB(38, 29, w - 38, h - 32);
      canvas.drawRRect(RRect.fromRectAndRadius(inset, const Radius.circular(16)), border);
    }
    if (spread && frame == BookTheme.folio) {
      // 织带只占书脊，不侵入两栏正文。
      final ribbon = Path()
        ..moveTo(mid - 9, 10)
        ..relativeLineTo(18, 0)
        ..relativeLineTo(0, 86)
        ..relativeLineTo(-9, -10)
        ..relativeLineTo(-9, 10)
        ..close();
      canvas.drawShadow(ribbon, Colors.black54, 3, false);
      canvas.drawPath(ribbon, Paint()..color = const Color(0xff913729));
      canvas.drawPath(
        Path()
          ..moveTo(mid - 6, 10)
          ..lineTo(mid - 6, 88)
          ..relativeLineTo(6, -7)
          ..relativeLineTo(6, 7)
          ..lineTo(mid + 6, 10),
        Paint()
          ..style = PaintingStyle.stroke
          ..color = const Color(0xffebba75)
          ..strokeWidth = .8,
      );
    }
    for (final right in [false, true]) {
      for (final bottom in [false, true]) {
        canvas.save();
        canvas.translate(right ? w : 0, bottom ? h : 0);
        canvas.scale(right ? -1 : 1, bottom ? -1 : 1);
        // 下方角花略收窄，避免和页脚两端的装饰线重叠。
        if (bottom && !gilt) canvas.scale(.82);
        if (w < 320) canvas.scale(w / 320);
        frame.paintCorner(canvas, dark);
        canvas.restore();
      }
    }
  }

  void _paintGold(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final mid = w / 2;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..color = dark ? const Color(0xbcbc9659) : const Color(0xae8c6928);
    final cap = Path()
      ..moveTo(1, 69)
      ..lineTo(1, 10)
      ..quadraticBezierTo(1, 1, 10, 1)
      ..lineTo(69, 1)
      ..lineTo(58, 11)
      ..lineTo(32, 11)
      ..quadraticBezierTo(26, 11, 22, 15)
      ..lineTo(15, 22)
      ..quadraticBezierTo(12, 26, 12, 32)
      ..lineTo(12, 58)
      ..close();
    final brass = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xffa17236), Color(0xffecd395), Color(0xff916832), Color(0xffe6ce93), Color(0xff795128)],
      ).createShader(const Rect.fromLTWH(0, 0, 32, 32));
    for (final right in [false, true]) {
      canvas.save();
      if (right) {
        canvas.translate(w, 0);
        canvas.scale(-1, 1);
      }
      if (spread || !right) canvas.drawRect(Rect.fromLTRB(42, 31, spread ? mid - 19 : w - 42, h - 33), line);
      for (final bottom in [false, true]) {
        canvas.save();
        if (bottom) {
          canvas.translate(0, h);
          canvas.scale(1, -1);
        }
        canvas.drawPath(cap, brass);
        canvas.drawPath(cap, line);
        canvas.translate(42, bottom ? 33 : 31);
        if (spread) canvas.drawRect(Rect.fromLTWH(mid - 73, 0, 12, 11), line);
        canvas.restore();
      }
      canvas.restore();
    }
    if (spread) {
      line
        ..color = const Color(0xffbd9657)
        ..strokeWidth = 1.6;
      for (var i = 0; i < 6; i++) {
        final y = 73 + (h - 146) * i / 5;
        canvas.drawLine(Offset(mid - 6, y), Offset(mid + 6, y), line);
      }
    }
  }

  @override
  bool shouldRepaint(_EpubFramePainter old) => old.dark != dark || old.spread != spread || old.frame != frame;
}

extension BookFrameArt on BookTheme {
  List<Color> coverColors(bool dark) => switch (this) {
    BookTheme.plain => List.filled(3, paper(dark)),
    BookTheme.lantern => const [Color(0xff405843), Color(0xff1a362f), Color(0xff101d18)],
    BookTheme.seasons =>
      dark
          ? const [Color(0xff253f43), Color(0xff10282f), Color(0xff182d30)]
          : const [Color(0xff35645f), Color(0xff183e46), Color(0xff244c50)],
    BookTheme.folio => const [Color(0xff85553b), Color(0xff542e22), Color(0xff2f1a17)],
    BookTheme.tide => const [Color(0xff357da1), Color(0xff17446e), Color(0xff102741)],
    BookTheme.orrery => const [Color(0xff574479), Color(0xff3c2b60), Color(0xff201838)],
    BookTheme.petal => const [Color(0xffb46782), Color(0xff914561), Color(0xff4d2438)],
    BookTheme.jade => const [Color(0xff346d67), Color(0xff17534e), Color(0xff092e2d)],
  };

  // 在左上角坐标系绘制，长边贴着书缘，给正文和页脚留出空间。
  void paintCorner(Canvas canvas, bool dark) {
    if (this == BookTheme.plain) return;
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..color = switch (this) {
        BookTheme.plain => Colors.transparent,
        BookTheme.lantern => Color(dark ? 0xffffcd80 : 0xff915d27),
        BookTheme.seasons => Color(dark ? 0xffebce9d : 0xff956331),
        BookTheme.folio => Color(dark ? 0xffeabb79 : 0xff90582a),
        BookTheme.tide => Color(dark ? 0xff96d9fa : 0xff276e9b),
        BookTheme.jade => Color(dark ? 0xffb7decf : 0xff34766e),
        BookTheme.orrery => Color(dark ? 0xffedd199 : 0xff895f2c),
        BookTheme.petal => Color(dark ? 0xffefc49d : 0xff905941),
      };
    final fill = Paint()..color = pen.color;
    if (this == BookTheme.lantern) {
      // 回纹沿两条书边展开，翻到下角仍保持相同的朝向。
      canvas.save();
      canvas.translate(23, 21);
      canvas.drawRect(const Rect.fromLTWH(-9, -9, 18, 18), pen..strokeWidth = 1.25);
      for (var i = 0; i < 2; i++) {
        canvas.drawPath(
          Path()
            ..moveTo(9, -4)
            ..lineTo(31, -4)
            ..lineTo(31, 3)
            ..lineTo(18, 3)
            ..lineTo(18, 0)
            ..lineTo(26, 0)
            ..moveTo(35, -4)
            ..lineTo(86, -4)
            ..moveTo(35, 0)
            ..lineTo(62, 0),
          pen,
        );
        canvas.drawCircle(const Offset(90, -4), 1.6, fill);
        canvas.rotate(math.pi / 2);
      }
      canvas.rotate(math.pi / 4);
      canvas.drawRect(const Rect.fromLTWH(-5, -5, 10, 10), pen);
      canvas.drawCircle(Offset.zero, 3, fill..color = const Color(0xffcc5737));
      canvas.restore();
    } else if (this == BookTheme.seasons) {
      canvas.save();
      canvas.scale(3);
      _silkCorner(canvas, pen..strokeWidth = 1.2);
      canvas.restore();
    } else if (this == BookTheme.folio) {
      canvas.drawPath(
        Path()
          ..moveTo(29, 19)
          ..lineTo(88, 19)
          ..lineTo(48, 26)
          ..lineTo(36, 38)
          ..lineTo(29, 79)
          ..close(),
        fill,
      );
      canvas.drawPath(
        Path()
          ..moveTo(34, 89)
          ..quadraticBezierTo(37, 27, 103, 25)
          ..moveTo(42, 63)
          ..quadraticBezierTo(44, 37, 73, 37),
        pen,
      );
      canvas.drawCircle(const Offset(41, 31), 4, fill..color = const Color(0xffedb969));
    } else if (this == BookTheme.tide) {
      canvas.drawPath(
        Path()
          ..moveTo(30, 93)
          ..lineTo(30, 45)
          ..quadraticBezierTo(30, 23, 54, 23)
          ..lineTo(124, 23)
          ..moveTo(35, 64)
          ..cubicTo(35, 33, 55, 33, 86, 33),
        pen,
      );
      for (final (point, radius) in const [(Offset(43, 33), 5.0), (Offset(54, 28), 2.5), (Offset(36, 44), 2.0)]) {
        canvas.drawCircle(point, radius, pen);
        canvas.drawCircle(point.translate(-radius * .28, -radius * .32), radius * .28, fill);
      }
      canvas.drawCircle(const Offset(65, 28), 2.5, fill..color = const Color(0xffed9763));
    } else if (this == BookTheme.jade) {
      canvas.drawPath(
        Path()
          ..moveTo(31, 83)
          ..cubicTo(44, 67, 29, 38, 50, 38)
          ..cubicTo(66, 38, 63, 54, 52, 54)
          ..cubicTo(45, 54, 47, 45, 52, 45)
          ..moveTo(37, 69)
          ..cubicTo(43, 55, 63, 67, 70, 48)
          ..quadraticBezierTo(74, 35, 88, 35)
          ..lineTo(109, 35)
          ..quadraticBezierTo(119, 35, 119, 28)
          ..lineTo(145, 28)
          ..moveTo(48, 28)
          ..lineTo(76, 28)
          ..quadraticBezierTo(83, 28, 83, 23)
          ..lineTo(137, 23),
        pen..strokeWidth = 1.35,
      );
      canvas.drawCircle(const Offset(68, 38), 4.5, fill..color = Color(dark ? 0xffffd69a : 0xffde8b4c));
    } else if (this == BookTheme.orrery) {
      const center = Offset(42, 31);
      for (final r in [34.0, 39.0]) {
        canvas.drawArc(Rect.fromCircle(center: center, radius: r), 0, 1.5708, false, pen);
      }
      for (int i = 0; i <= 12; i++) {
        final angle = i * 1.5708 / 12;
        canvas.drawLine(
          center + Offset.fromDirection(angle, i % 3 == 0 ? 30 : 34),
          center + Offset.fromDirection(angle, 39),
          pen,
        );
      }
      canvas.save();
      canvas.translate(58, 46);
      canvas.rotate(-.52);
      canvas.drawCircle(Offset.zero, 6, fill);
      canvas.drawOval(const Rect.fromLTWH(-15, -4, 30, 8), pen);
      canvas.restore();
      for (final point in const [Offset(14, 14), Offset(92, 41), Offset(51, 84)]) {
        final star = Path()..moveTo(0, -6);
        for (int i = 0; i < 4; i++) {
          final end = Offset.fromDirection(i * 1.5708, 6);
          star.quadraticBezierTo(0, 0, end.dx, end.dy);
        }
        canvas.drawPath(star.shift(point), fill);
      }
    } else {
      canvas.drawPath(
        Path()
          ..moveTo(13, 112)
          ..quadraticBezierTo(17, 55, 34, 35)
          ..quadraticBezierTo(50, 12, 144, 14)
          ..moveTo(25, 44)
          ..quadraticBezierTo(48, 30, 75, 43)
          ..moveTo(22, 57)
          ..quadraticBezierTo(36, 60, 41, 87),
        pen..strokeWidth = 1.3,
      );
      paintFlowerCorner(canvas, dark);
    }
  }
}
