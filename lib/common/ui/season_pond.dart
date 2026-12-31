part of 'landscape.dart';

Widget _pondStage(
  _Scenery art,
  Ornament source,
  Ornament target,
  double t, [
  SnapshotController? snapshots,
  _PondSprites? sprites,
  double ratio = 1,
]) {
  final dark = art.dark;
  final from = PondSeason.values[_HomeBackdrop.scenes.indexOf(source)];
  final to = PondSeason.values[_HomeBackdrop.scenes.indexOf(target)];
  Widget still(PondSeason season, double opacity) {
    final child = CustomPaint(painter: _Still(season, dark));
    return Opacity(
      key: ValueKey((season, dark)),
      opacity: opacity,
      child: snapshots == null
          ? RepaintBoundary(child: child)
          : SnapshotWidget(controller: snapshots, autoresize: true, child: child),
    );
  }

  // 只混合天空与水色，景物按各自的生长点绘制。
  final u = _beat(t, 0, .56);
  final flight = CustomPaint(painter: _Flight(t, dark, from, to, sprites, ratio));
  return ClipRect(
    child: Stack(
      fit: StackFit.expand,
      children: [
        if (u < 1) still(from, 1),
        if (u > 0) still(to, u),
        from == to ? art.snapshot(flight) : flight,
      ],
    ),
  );
}

enum PondSeason { spring, summer, autumn, winter }

class _Silk extends CustomPainter {
  const _Silk();
  @override
  void paint(Canvas c, Size size) {
    final r = math.Random(143);
    // 多铺半个点到纹理边界外，拼接处和内部的颗粒密度一致。
    const width = 1.25;
    final side = size.width + width;
    for (final color in const [Color(0x16fff5cf), Color(0x100f2519)]) {
      final points = Float32List((side * side / 23).ceil() * 2);
      for (int i = 0; i < points.length; i++) {
        points[i] = side * r.nextDouble() - width / 2;
      }
      c.drawRawPoints(
        ui.PointMode.points,
        points,
        Paint()
          ..strokeWidth = width
          ..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_Silk old) => false;
}

class _Still extends CustomPainter {
  final PondSeason season;
  final bool dark;
  _Still(this.season, this.dark);
  @override
  bool shouldRepaint(_Still old) => old.season != season || old.dark != dark;
  @override
  void paint(Canvas c, Size size) {
    final lights = _PondSprites();
    _Pond(c, size, dark, sprites: lights).wash(season);
    lights.clear();
  }
}

// 只在本次转场复用局部图像，摆动仍由外层画布控制。
class _PondSprites {
  final images = <Object, (ui.Image, int)>{};
  (Size, bool, double)? frame;

  void clear() {
    for (final (image, _) in images.values) {
      image.dispose();
    }
    images.clear();
  }
}

class _Pond {
  Canvas c;
  final _PondSprites? sprites;
  final double ratio;
  int _samples = 0;
  final bool dark;
  final double w, h;
  var rand = math.Random(81);
  _Pond(this.c, Size s, this.dark, {double? unit, this.sprites, this.ratio = 1})
    : w = s.width / (unit ?? scale(s)),
      h = s.height / (unit ?? scale(s)) {
    c.scale(unit ?? scale(s));
  }
  static double scale(Size s) => math.min(s.width / 390, s.height / 790);
  double r() {
    _samples++;
    return rand.nextDouble();
  }

  void stamp(Object name, Rect bounds, VoidCallback draw) {
    final cache = sprites;
    if (cache == null) return draw();
    final saved = cache.images[name];
    final ui.Image image;
    if (saved == null) {
      final recorder = ui.PictureRecorder();
      final original = c;
      final start = _samples;
      c = Canvas(recorder)
        ..scale(ratio)
        ..translate(-bounds.left, -bounds.top);
      draw();
      c = original;
      final picture = recorder.endRecording();
      image = picture.toImageSync((bounds.width * ratio).ceil(), (bounds.height * ratio).ceil());
      picture.dispose();
      cache.images[name] = (image, _samples - start);
    } else {
      image = saved.$1;
      // 复用枝叶也要推进随机序列，保持后续花朵和水纹的位置。
      for (int i = 0; i < saved.$2; i++) {
        rand.nextDouble();
      }
    }
    c.drawImageRect(image, Offset.zero & (bounds.size * ratio), bounds, Paint()..filterQuality = FilterQuality.low);
  }

  Color tone(int a, int b) => Color(dark ? b : a);
  int _mix(int a, int b, double t) => Color.lerp(Color(a), Color(b), t)!.toARGB32();
  Paint fill(int color) => Paint()..color = Color(color);
  Paint line(int color, [double width = 1]) => fill(color)
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round;
  void at(double x, double y, double angle, double k, void Function() draw) {
    c.save();
    c.translate(x, y);
    c.rotate(angle);
    c.scale(k);
    draw();
    c.restore();
  }

  void oval(double x, double y, double rx, double ry, Paint p) =>
      c.drawOval(Rect.fromCenter(center: Offset(x, y), width: 2 * rx, height: 2 * ry), p);
  Paint grad(double y, double end, List<int> colors) => Paint()
    ..shader = ui.Gradient.linear(
      Offset(0, y),
      Offset(0, end),
      colors.map(Color.new).toList(),
      List.generate(colors.length, (i) => i / (colors.length - 1)),
    );
  void light(double x, double y, double radius, int color) {
    final p = Offset(x, y);
    final tint = Color(color);
    c.drawCircle(p, radius, Paint()..shader = ui.Gradient.radial(p, radius, [tint, tint.withAlpha(0)]));
  }

  void wash(PondSeason season) {
    final summer = season == PondSeason.summer, fall = season == PondSeason.autumn, snow = season == PondSeason.winter;
    final water = h - (summer ? 355 : 204);
    c.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      grad(
        0,
        h,
        fall
            ? (dark ? [0xff1c2237, 0xff493238, 0xff75412f] : [0xffdca55d, 0xffffe2ac, 0xffdb9b54])
            : snow
            ? (dark ? [0xff1c2944, 0xff2d4a64, 0xff64718a] : [0xffa5bad2, 0xffe3e8ed, 0xffa0b3c2])
            : dark
            ? (summer ? [0xff163b3d, 0xff102a31, 0xff154749] : [0xff243649, 0xff182937, 0xff293e4d])
            : (summer ? [0xff97cabe, 0xffd9e4cc, 0xff8ec5b6, 0xff478e82] : [0xffccd4b8, 0xffefebd9, 0xffd3d7c3, 0xff9eb4a1]),
      ),
    );
    // 整片水岸只有两种柔光，复用同一渐变，避免换季首帧生成数百个着色器。
    for (int i = 0; i < w * .56; i++) {
      final color = i.isEven ? 0x10fffad7 : 0x091d483b;
      at(w * r(), h * r(), 0, (10 + r() * 96) / 96, () {
        stamp(color, const Rect.fromLTWH(-96, -96, 192, 192), () => light(0, 0, 96, color));
      });
    }
    c.drawRect(
      Rect.fromLTRB(0, water, w, h),
      grad(
        water,
        h,
        fall
            ? (dark ? [0x00452429, 0xff482932, 0xff342432] : [0x00ac6c3e, 0xffad6838, 0xffe2b466])
            : snow
            ? (dark ? [0x001b2f46, 0xff18304b, 0xff4c6179] : [0x009faab1, 0xff55738b, 0xffaec8d4])
            : dark
            ? [0x00184647, 0xff11313d, 0xff15404b]
            : summer
            ? [0x002d8176, 0xc23b9082, 0xff549987]
            : [0x00afbda5, 0xdd99ac9a, 0xffbdc8ad],
      ),
    );
    final gold = tone(0xffffe8a6, 0xffffcf77);
    for (int i = 0; i < w * 3.2; i++) {
      final y = r(), x = w * r();
      final dy = water + 30 + y * (h - water - 30);
      final glint = summer && (x - w * (.36 + .12 * math.sin(y * 9))).abs() < r() * 97;
      final color = glint
          ? gold
          : i % 3 == 0
          ? const Color(0xff144f48)
          : const Color(0xfffffaec);
      oval(
        x,
        dy,
        1 + r() * 26,
        .23 + r() * .9,
        Paint()..color = color.withValues(alpha: (.08 + r() * (glint ? .77 : .33)) * math.min(1, y * 6) * (dark ? .58 : 1)),
      );
    }
    if (season == PondSeason.spring) {
      for (int i = 0; i < w * 1.3; i++) {
        final x = r() * w, y = r() * (h - 112);
        c.drawLine(
          Offset(x, y),
          Offset(x - 8 * r(), y + 4 + r() * 30),
          line(i % 4 == 0 ? 0x95ffffff : 0x45ffffff, .35 + r() * .65),
        );
      }
      for (int i = 0; i < 23; i++) {
        final x = r() * w, y = h - 163 + r() * 163;
        ring(x, y, 9 + r() * 32, .52);
        if (i.isEven) at(x, y, -.4 + r(), .3 + r() * .55, () => oval(0, 0, 10, 3, grad(-3, 3, [0xfffff3d5, 0xffec858c])));
      }
    }
  }

  void ring(double x, double y, double radius, double alpha) {
    for (int j = 0; j < 3; j++) {
      final a = radius * (1 - j * .26);
      final box = Rect.fromCenter(center: Offset(x, y), width: 2 * a, height: a * .34);
      c.drawArc(box, j * 2.4, 4.6, false, line(const Color(0xfffff7d3).withValues(alpha: alpha).toARGB32(), .94));
    }
  }

  void leaf(double x, double y, double angle, double length, double half, int base, int tip) {
    at(x, y, angle, 1, () {
      final shape = Path()
        ..quadraticBezierTo(length * .42, -half * 2, length, 0)
        ..quadraticBezierTo(length * .43, half * 1.6, 0, 0);
      c.drawPath(shape, Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(length, 0), [Color(base), Color(tip)]));
      c.drawPath(shape, line(0x694f5029, .55));
      c.drawLine(Offset.zero, Offset(length * .92, 0), line(0x90ffe2a1, .62));
    });
  }

  void pivot(double x, double y, double angle, double scale, VoidCallback draw) {
    if (scale <= 0) return;
    at(x, y, angle, scale, () {
      c.translate(-x, -y);
      draw();
    });
  }

  // 枝叶保持近景比例，绕枝根摆动，随风从边缘进出。
  void sweep(double x, double y, double dx, double dy, double angle, double growth, VoidCallback draw) {
    final away = 1 - growth;
    c.save();
    c.translate(dx * away, dy * away);
    pivot(x, y, angle * math.sin(away * math.pi * .74), 1 - .09 * away, draw);
    c.restore();
  }

  void willow() {
    for (int j = 0; j < 9; j++) {
      final start = w - 164 + j * 23, end = 75 + r() * 256;
      final p = Path()
        ..moveTo(start, -5)
        ..relativeCubicTo(-28, 62, -26, end * .76, -68, end);
      c.drawPath(p, line(0xaa796735, .94));
      final curve = p.computeMetrics().first;
      for (double d = 6; d < curve.length; d += 13 + r() * 14) {
        final t = curve.getTangentForOffset(d)!;
        leaf(
          t.position.dx,
          t.position.dy,
          -t.angle + (r() - .5) * 1.05,
          25 + r() * 51,
          1.1 + r() * 1.7,
          0xff6c7d36,
          0xffbed16e,
        );
        if (r() < .22) oval(t.position.dx, t.position.dy + 6, 1.3, 2.3, fill(0xeafffff1));
      }
    }
  }

  void bamboo() {
    light(136, 60, 150, dark ? 0x7098cfaf : 0xffffe69a);
    for (int i = 0; i < 135; i++) {
      final x = r() * 208, y = r() * 160;
      light(x, y, 4 + r() * 16, 0x65fff2b3);
      if (i % 3 == 0) at(x, y, -.42, 1, () => oval(0, 0, 2 + r() * 6, 2, fill(0xbffffcd2)));
    }
    for (int i = 0; i < 6; i++) {
      final a = .18 + i * .245, len = 120 + r() * 154;
      final tip = Offset.fromDirection(a, len);
      c.drawLine(Offset.zero, tip, line(0xff6e7836, 1.5));
      for (int j = 0; j < 8; j++) {
        final p = tip * (.19 + j * .105);
        leaf(
          p.dx,
          p.dy,
          a + (j.isEven ? 1 : -1) * (.35 + r() * .64),
          37 + r() * 60,
          4 + r() * 5,
          0xff184f42,
          i.isEven ? 0xff83a85b : 0xff437c50,
        );
      }
    }
  }

  void crabapple(double open, {double frost = 0}) {
    c.translate(0, h - 246);
    final wood = Path()
      ..moveTo(-20, -104)
      ..cubicTo(60, -13, 154, 64, 336, 92)
      ..moveTo(118, 14)
      ..quadraticBezierTo(50, -61, 16, -257)
      ..moveTo(65, -85)
      ..quadraticBezierTo(80, -155, 151, -224)
      ..moveTo(192, 58)
      ..quadraticBezierTo(132, -74, 53, -101)
      ..moveTo(265, 80)
      ..quadraticBezierTo(304, 55, 357, 49);
    for (final curve in wood.computeMetrics()) {
      final limb = curve.extractPath(0, curve.length);
      branch(limb, curve.length * .034);
      if (frost > 0) {
        c.drawPath(limb.shift(Offset(0, -curve.length * .014)), line(dark ? 0xffb9d5e5 : 0xfff9fdff, 5 * frost));
      }
      for (double d = 17; d < curve.length; d += 24 + r() * 34) {
        final t = curve.getTangentForOffset(d)!;
        final p = t.position;
        final bloom = _beat(open, .27 * d / curve.length, .73 + .27 * d / curve.length);
        for (int j = 0; j < 4; j++) {
          leaf(
            p.dx,
            p.dy,
            -t.angle + (j.isEven ? 1 : -1) * (.41 + r() * 1.38),
            (16 + r() * 29) * (1 - frost),
            (5 + r() * 5) * (1 - frost),
            0xff495632,
            0xffa6ab5b,
          );
        }
        for (int j = 0; j < 3; j++) {
          final q = p + Offset.fromDirection(r() * math.pi * 2, 11 + r() * 25);
          c.drawLine(p, q, line(0xff775039, 1.1));
          at(q.dx, q.dy, r() * math.pi, .43 + r() * .38, () {
            oval(0, 0, 7, 11, grad(-11, 11, [0xffffd3bc, 0xffcb3848, 0xff8f3431]));
            oval(-2, -4, 2, 4, fill(0x95ffede1));
          });
        }
        if (d < curve.length - 18 && r() < .6) {
          at(p.dx, p.dy, r() * 6, .44 + r() * .45, () => blossom(bloom));
        } else {
          at(p.dx, p.dy, -t.angle + .7, .19 + .61 * bloom, () {
            for (int i = -2; i <= 2; i++) {
              petal(i * .32, .52 - i.abs() * .042);
            }
            leaf(0, 0, -.68, 15, 3, 0xff635b33, 0xffad763e);
          });
        }
      }
    }
    for (final (x, y, k) in [
      (28, -195, .83),
      (74, -146, .96),
      (33, -73, 1.0),
      (102, -19, 1.15),
      (183, 28, .84),
      (248, 68, .78),
    ]) {
      at(x.toDouble(), y.toDouble(), r() * 5, k, () => blossom(_beat(open, x / 900, .7 + x / 900)));
    }
  }

  void blossom(double open) {
    c.scale(.19 + .81 * open, .58 + .42 * open);
    c.scale(1, .62 + r() * .42);
    for (int i = 0; i < 5; i++) {
      at(0, 0, 1.257 * i + .22 * r(), .78 + r() * .32, () {
        stamp('blossom', const Rect.fromLTWH(-22, -36, 46, 42), () {
          final p = Path()
            ..moveTo(0, 2)
            ..cubicTo(-20, -12, -15, -32, -1, -26)
            ..cubicTo(12, -35, 22, -14, 0, 2);
          c.drawPath(p, grad(-29, 0, [0xffef8294, 0xffffe4d5, 0xffffdcca, 0xffd26468]));
          c.drawPath(p, line(0xb0b9655b, .68));
          for (int j = -3; j <= 3; j++) {
            c.drawPath(
              Path()
                ..moveTo(0, 0)
                ..quadraticBezierTo(j * 4, -15, j * 2.7, -22),
              line(0x45ca5852, .5),
            );
          }
        });
      });
    }
    for (int j = 0; j < 21; j++) {
      final p = Offset.fromDirection(j * 2.4, 4 + r() * 8);
      c.drawLine(Offset.zero, p, line(0xff945434, .65));
      c.drawCircle(p, 1.22, fill(0xffffc751));
    }
  }

  void lotus(double open, {double pink = 0, double frost = 0}) {
    c.translate(w, h - 266);
    final stem = 1 - math.max(pink, frost);
    if (stem > 0) {
      for (final (x, y) in [(-102, -72), (-29, -163), (-56, -76), (-121, -14)]) {
        c.drawPath(
          Path()
            ..moveTo(x.toDouble(), y.toDouble())
            ..quadraticBezierTo(x + 10, y + 16, x + 19, 18),
          line(0xff738941, 2.4 * stem),
        );
      }
    }
    for (final (x, y, k, a) in [
      (-96, -77, .58, -.19),
      (-25, -114, .44, .38),
      (-43, -32, 1.0, .14),
      (-119, -19, .82, -.38),
      (-70, 6, .92, .22),
    ]) {
      at(x.toDouble(), y.toDouble(), a, k, () {
        c.scale(.23 + .77 * math.max(open, frost), .46 + .54 * open);
        final shape = Path()
          ..moveTo(-51, 4)
          ..cubicTo(-35, -29, 8, -25, 18, -17)
          ..cubicTo(35, -31, 56, -3, 52, 6)
          ..cubicTo(33, 14, 21, 18, 4, 7)
          ..quadraticBezierTo(-13, 25, -51, 4);
        int tint(int green, int blush, int ice) => _mix(_mix(green, blush, pink), ice, frost);
        c.drawPath(
          shape,
          grad(-23, 14, [
            tint(0xffa9ba65, 0xffed8097, 0xffeaffff),
            tint(0xff548553, 0xffffc0b7, 0xff99bcd1),
            tint(0xff236e5f, 0xffef7790, 0xff608599),
            tint(0xff417456, 0xffffd9c2, 0xffcbebf9),
          ]),
        );
        c.drawPath(shape, line(tint(0xffd7ca74, 0xffbd4557, 0xfff8ffff), .84 + 2 * frost));
        final rim = Path()
          ..moveTo(-51, 4)
          ..quadraticBezierTo(-24, 20, 4, 7)
          ..quadraticBezierTo(28, 19, 52, 6)
          ..cubicTo(32, 11, 16, 5, 5, 3)
          ..quadraticBezierTo(-26, 17, -51, 4);
        c.drawPath(rim, grad(3, 16, [tint(0xffc6d17c, 0xffffeedb, 0xfff1fbff), tint(0xff518658, 0xffdf6b76, 0xff819fb3)]));
        c.drawPath(rim, line(0x9ff9e49d, .8));
        c.save();
        c.clipPath(shape);
        for (int j = 0; j < 21; j++) {
          final v = Offset.fromDirection(j * .3 + r() * .14, 58);
          for (int k = 0; k < 4; k++) {
            final q = Offset(v.dx * .37, v.dy * .24);
            c.drawLine(
              q,
              q + Offset.fromDirection(j * .3 + (k - 2) * .25, 22),
              line(_mix(0x36ffe9ad, 0xa5ffffff, frost), .45 + .38 * frost),
            );
          }
          c.drawPath(
            Path()..quadraticBezierTo(v.dx * .54, v.dy * .3, v.dx, v.dy),
            line(_mix(0x6effedac, 0xeaffffff, frost), .47 + .64 * frost),
          );
        }
        c.restore();
        c.translate(r() * 24 - 12, 0);
        for (int i = 0; i < 4; i++) {
          final dx = 8 + 8 * math.sin(y + i), dy = -4 + 5 * math.cos(x + i);
          oval(dx, dy, 1.7, 1, fill(0x998ad9df));
          oval(dx - .46, dy - .5, .6, .48, fill(0xfffefff2));
        }
        oval(-9, -4, 4, 2.7, fill(0x8230503c));
        oval(-9, -5.2, 3.8, 2.4, fill(0xb4d3f5e8));
        oval(-10, -6, 1.7, 1, fill(0xffffffff));
      });
    }
    at(-29, -164, .17, .57 * stem, () {
      for (int j = -1; j <= 1; j++) {
        petal(j * .42, .84);
      }
    });
    at(-62, -68, -.16, 1.08 * (1 - frost), () {
      for (int j = -3; j <= 3; j++) {
        petal(j * (.07 + .36 * open), 1.1 - .07 * j.abs());
      }
      oval(0, -5, 12, 7, fill(0xffdaa132));
      for (int j = 0; j < 45; j++) {
        final x = r() * 32 - 16, y = -3 - r() * 13;
        c.drawLine(Offset(x, 0), Offset(x, y), line(0xffda8927, .8));
        oval(x, y, 1.3, 1.6, fill(0xffffd966));
      }
      for (final a in [-1.8, 1.8, -1.32, 1.32, -.55, .55]) {
        at(0, 1, 0, 1, () {
          c.scale(1, .58);
          petal(a * (.13 + .87 * open), 1.01);
        });
      }
    });
    for (int i = 0; i < 68; i++) {
      oval(-50 + r() * 70, 23 + r() * 74, open * (2 + r() * 14), 1 + r() * 1.7, fill(i % 4 == 0 ? 0x68fff1b9 : 0x49ffaf96));
    }
  }

  void petal(double a, double k) {
    at(0, 0, a, k, () {
      stamp('petal', const Rect.fromLTWH(-24, -50, 48, 55), () {
        final p = Path()
          ..cubicTo(-18, -8, -16, -23, 0, -47)
          ..cubicTo(12, -27, 25, -10, 0, 0);
        c.drawPath(p, grad(-47, 0, [0xffdc5476, 0xfffca2b2, 0xffffecdc, 0xfffff2d0]));
        c.drawPath(p, line(0xffc56670, .6));
        for (int j = -4; j <= 4; j++) {
          c.drawPath(Path()..quadraticBezierTo(j * 5, -18, 0, -45), line(0x5edc5874, .48));
        }
      });
    });
  }
}

class _Flight extends CustomPainter {
  final double t;
  final bool dark;
  final PondSeason from, to;
  final _PondSprites? sprites;
  final double ratio;
  _Flight(this.t, this.dark, this.from, this.to, this.sprites, this.ratio);
  @override
  bool shouldRepaint(_Flight old) => old.t != t || old.ratio != ratio || old.dark != dark || old.to != to || old.from != from;
  @override
  void paint(Canvas canvas, Size size) {
    // 宽屏侧栏只遮住远景，前景从内容区边缘探入。
    final inset = switch (size.width) {
      >= 1060 when isDesktop => 212.0,
      >= 600 when isDesktop => 76.0,
      >= 900 when isTablet(size) => 160.0,
      _ when isTablet(size) => 76.0,
      _ => 0.0,
    };
    canvas.translate(inset, 0);
    final area = Size(size.width - inset, size.height);
    final frame = (area, dark, ratio);
    final cache = sprites;
    if (cache != null && cache.frame != frame) {
      cache
        ..clear()
        ..frame = frame;
    }
    final p = _Pond(canvas, area, dark, sprites: sprites, ratio: _Pond.scale(area) * ratio);
    final w = p.w, h = p.h;
    double beat(double a, double b) => _beat(t, a, b);
    bool connects(PondSeason a, PondSeason b) => (from == a && to == b) || (from == b && to == a);
    final perch = connects(PondSeason.autumn, PondSeason.winter);
    final winter = to == PondSeason.winter ? t : 1 - t;
    final plumage = _beat(winter, .12, .88);
    for (final entering in [false, true]) {
      final season = entering ? to : from;
      // 让前一季的近景多停一拍，枝头先交接，水岸随后接上。
      final springThaw = season == PondSeason.spring && connects(PondSeason.spring, PondSeason.winter);
      final petalFlight = season == PondSeason.summer && connects(PondSeason.spring, PondSeason.summer);
      final summer = to == PondSeason.summer ? t : 1 - t;
      final growth = springThaw
          ? _beat(1 - winter, .02, .51)
          : petalFlight
          ? _beat(summer, .08, .23)
          : entering
          ? beat(.06, .74)
          : 1 - beat(0, .7);
      final canopy = entering ? beat(.02, .56) : 1 - beat(0, .55);
      if (growth == 0 && canopy == 0) continue;
      p.rand = math.Random(81);

      final open = entering ? beat(.36, .94) : 1 - beat(.11, .61);
      final sway = math.sin(growth * math.pi);
      canvas.save();
      switch (season) {
        case PondSeason.spring:
          p.sweep(w, 0, 340, -160, -.32, canopy, () => p.stamp('willow', Rect.fromLTWH(w - 272, -16, 312, 316), p.willow));
          if (springThaw) {
            final thaw = 1 - winter;
            p.sweep(
              0,
              h - 350,
              -432,
              -66,
              -.24,
              growth,
              () => p.crabapple(_beat(thaw, .36, .96), frost: 1 - _beat(thaw, .22, .65)),
            );
          } else {
            p.sweep(0, h - 350, -432, -66, -.24, growth, () => p.crabapple(open));
          }
        case PondSeason.summer:
          p.sweep(
            0,
            0,
            -362,
            -134,
            -.26,
            canopy,
            () => p.stamp('bamboo', const Rect.fromLTWH(-60, -100, 360, 360), p.bamboo),
          );
          if (petalFlight) {
            // 花心从海棠枝头落到水面，再随荷梗升起。
            final fall = _beat(summer, .08, .46), rise = _beat(summer, .44, .89);
            final x = ui.lerpDouble(183, w - 62, fall)! - 42 * math.sin(math.pi * fall);
            final y = h - 218 + 84 * fall - 200 * rise;
            final size = .25 * growth + .75 * rise;
            p.at(x, y, .71 * math.sin(fall * math.pi), size, () {
              p.c.translate(62 - w, 334 - h);
              p.lotus(_beat(summer, .5, .94), pink: 1 - _beat(summer, .41, .72));
            });
            p.ring(w - 62, h - 132, 88 * rise, math.sin(rise * math.pi) * .86);
          } else if (connects(PondSeason.summer, PondSeason.winter)) {
            // 先在原位结霜，再把带着叶脉的冰片压向水面。
            final sink = _beat(winter, .16, .61);
            p.at(w - 56 - 90 * sink, h - 248 + 149 * sink, -.12 * sink, 1 - _beat(winter, .52, .69), () {
              p.c.scale(1, 1 - .59 * sink);
              p.c.translate(56 - w, 248 - h);
              p.lotus(1 - _beat(winter, .15, .57), frost: _beat(winter, .03, .43));
            });
          } else {
            p.pivot(w - 56, h - 248, .32 * sway, growth, () => p.lotus(open));
          }
        case PondSeason.autumn:
          p.autumn(growth, open);
          if (!perch) p.sweep(w, h - 284, 313, 48, .31, growth, () => p.at(w, 0, 0, 1, () => p.perch(0)));
        case PondSeason.winter:
          p.winter(growth, open, connects(PondSeason.summer, PondSeason.winter));
          if (!perch) p.sweep(w, h - 427, 312, 28, -.27, growth, () => p.at(w, 0, 0, 1, () => p.perch(1)));
      }
      canvas.restore();
    }
    if (perch) {
      p.at(w, 0, 0, 1, () => p.perch(plumage));
    }
    if (dark) canvas.drawColor(const Color(0x30102739), BlendMode.srcOver);
    if (t > 0 && t < 1) p.crossing(from, to, t);
    if (perch) {
      final turn = math.sin(plumage * math.pi);
      p.rand = math.Random(42);
      p.at(
        w - 92 - 36 * plumage,
        h - 280 - 32 * plumage,
        -.14 + .21 * turn,
        1 + .08 * plumage,
        () => p.sparrow(plumage, .34 * turn, math.sin(t * math.pi * 5)),
      );
      return;
    }
    // 燕鱼向右、雀鸟向左，切换方向不影响朝向。
    for (final entering in [false, true]) {
      final season = entering ? to : from;
      if (season == PondSeason.autumn || season == PondSeason.winter) {
        final snow = season == PondSeason.winter;
        final u = entering ? beat(.38, 1) : beat(0, .54);
        if (entering ? u == 0 : u == 1) continue;
        final x = w - (snow ? 128 : 92), y = h - (snow ? 312 : 280);
        final air = entering ? 1 - u : u;
        final flap = math.sin(u * math.pi * 7);
        p.rand = math.Random(42);
        p.at(
          x + air * (entering ? w + 80 - x : -x - 95),
          y - air * 190 - 52 * math.sin(air * math.pi),
          -.14 + (entering ? -.35 : .36) * air,
          snow ? 1.08 : 1,
          () => p.sparrow(snow ? 1 : 0, math.min(1, air * 5), flap),
        );
        continue;
      }
      final spring = season == PondSeason.spring;
      for (int j = 0; j < 2; j++) {
        final u = entering ? beat(.17 + j * .08, .84 + j * .12) : beat(.09 + j * .08, .61 + j * .08);
        if (entering ? u == 0 : u == 1) continue;
        final x = w * (spring ? .68 + .16 * j : .46 + .14 * j);
        final y = h - (spring ? 364 - 63 * j : 181 + 35 * j);
        final amp = math.sin(u * math.pi);
        final dx = entering ? (x + 60) * u - 60 : x + (w + 95 - x) * u;
        if (spring) {
          p.at(dx, y + amp * 48 - (entering ? 1 - u : u) * 98, .23 + j * .12 + (1 - 2 * u) * amp, .96 - j * .1, () {
            p.swallow((j == 0 ? .52 : -.57) * (1 - amp) + math.sin(u * 5 * math.pi + j) * amp);
          });
        } else {
          p.at(
            dx,
            y - amp * 32,
            .45 * j - .21 - .35 * math.sin(2 * math.pi * u),
            1 - j * .13,
            () => p.fish(math.sin(u * 6 * math.pi) * amp),
          );
        }
      }
      if (!spring) {
        final u = entering ? beat(.22, .94) : beat(.06, .71);
        if (entering ? u == 0 : u == 1) continue;
        p.at(
          entering ? -54 + (w * .24 + 54) * u : w * .24 + (w * .76 + 64) * u,
          h - 357 - math.sin(math.pi * u) * 61,
          -.41 + .36 * math.sin(math.pi * u),
          .92,
          () => p.dragonfly(math.sin(math.pi * u) * math.sin(10 * math.pi * u)),
        );
      }
    }
  }
}

extension _Wildlife on _Pond {
  void swallow(double flap) {
    for (int i = 0; i < 2; i++) {
      final s = i == 0 ? 1.0 : -.62;
      at(0, 1, i == 0 ? -.13 : .24, 1, () {
        c.scale(1, s * (1 + flap * (i == 0 ? .63 : -.82)));
        final wing = Path()
          ..moveTo(12, 0)
          ..quadraticBezierTo(-6, -24, -57, -28)
          ..quadraticBezierTo(-32, -20, -15, 1);
        c.drawPath(wing, grad(-28, 0, [0xff1e2b40, 0xff63675f, 0xff243952]));
        for (int j = 0; j < 6; j++) {
          c.drawLine(Offset(-10 + j * 2, -j * 2), Offset(-42 + j * 3, -22), line(0x67efddbd, .68));
        }
      });
      c.drawPath(
        Path()
          ..moveTo(-9, -4)
          ..quadraticBezierTo(-21, 0, -50, 13 * s)
          ..lineTo(-9, 3),
        fill(0xff273949),
      );
    }
    oval(0, 0, 22, 8, grad(-7, 8, [0xff18293d, 0xff214766, 0xffe5c6a2, 0xffffebcb]));
    oval(16, -3, 9, 7, fill(0xff1b344b));
    oval(20, 1, 5, 4.3, fill(0xffc86132));
    c.drawPath(
      Path()
        ..moveTo(23, -4)
        ..lineTo(32, -2)
        ..lineTo(22, 0),
      fill(0xff362d22),
    );
    oval(19, -4, 1.4, 1.4, fill(0xfffaf8cc));
  }

  void fish(double swish) {
    final tail = Path()
      ..moveTo(-12, -3)
      ..cubicTo(-42, -5, -47, -29, -74, -25)
      ..cubicTo(-49, -22, -56, -1, -15, 0)
      ..cubicTo(-38, 6, -55, -6, -65, -12)
      ..quadraticBezierTo(-50, 14, -12, 3);
    at(-14, 0, swish * .48, 1, () {
      c.translate(14, 0);
      c.drawPath(tail, grad(-24, 6, [0x55fff2c2, 0xa4fff2ba, 0xcccc5d22]));
      c.drawPath(tail, line(0xc3ffe7a9, .78));
      for (int i = 0; i < 4; i++) {
        c.drawPath(
          Path()
            ..moveTo(-14, 0)
            ..cubicTo(-42, -1 - i.toDouble(), -47, -24 - i.toDouble(), -71 + i * 3, -24 + i * 1.6),
          line(0x85ffe5a4, .55),
        );
      }
    });
    for (final s in [1, -1]) {
      c.drawPath(
        Path()
          ..moveTo(6, 3 * s.toDouble())
          ..quadraticBezierTo(-2, 14 * s.toDouble(), -11, 12 * s.toDouble())
          ..lineTo(1, 2 * s.toDouble()),
        fill(0xb8ffbd71),
      );
    }
    final body = Path()
      ..moveTo(-27, 0)
      ..cubicTo(-4, -6, 2, -15, 20, -4)
      ..quadraticBezierTo(32, 6, 18, 7)
      ..quadraticBezierTo(0, 9, -27, 0);
    c.drawPath(body, grad(-9, 8, [0xffffc149, 0xffde5718, 0xffff9738, 0xffffefbe]));
    c.drawPath(body, line(0xffffdea1, .86));
    for (int j = 0; j < 6; j++) {
      c.drawArc(
        Rect.fromCenter(center: Offset(10 - j * 3, 0), width: 6, height: 11 - j * .92),
        2,
        2.6,
        false,
        line(0x8affedaa, .72),
      );
    }
    oval(17, -.5, 3, 3, fill(0xffffed98));
    oval(17, 0, 1.8, 1.9, fill(0xff393926));
  }

  void dragonfly(double flutter) {
    for (final a in [-1.0, 1.0]) {
      for (final b in [.3, .85]) {
        at(0, 0, a * b, 1, () {
          c.scale(1, .78 + flutter * .22);
          oval(20, 0, 22, 5.3, fill(0x73fff5da));
          oval(20, 0, 22, 5.3, line(0xbb815938, .77));
          for (int j = 0; j < 12; j++) {
            c.drawLine(Offset(3 + j * 3, 0), Offset(7 + j * 3, 4), line(0x8cb6a269, .55));
          }
        });
      }
    }
    c.drawLine(Offset.zero, const Offset(-39, 0), line(0xffbd3f16, 2.4));
    oval(2, 0, 8, 3.5, fill(0xffcf4920));
    oval(9, 0, 3, 4, fill(0xff803216));
  }
}
