part of 'landscape.dart';

/// 以悬浮导航上沿为零点，海水、沙滩和观测台继续铺到窗口底部。
class _TideView {
  final _Scenery art;
  final Canvas c;
  final double w, inset;
  const _TideView(this.art, this.c, this.w, this.inset);

  static double scale(Size s, double inset) => math.min(1.65, math.min(s.width / 390, (s.height - inset) / 460));
  static double beaconX(double w) => w * (w > 570 ? .35 : .21);
  double get x => w * (w > 620 ? .57 : .5);
  Offset get lamp => Offset(x + 162, -79);
  Offset get dial => Offset(x - 127, -60);
  Offset get conch => Offset(x - 64, -48);
  Offset get pool => Offset(x + 98, -78);
  Offset get medusa => Offset(x + 108, -225);
  Offset get fluke => Offset(w * .67, -79);
  Color sea(int day, int night) => art._sea(day, night);
  Color get foam => art._foam;
  Color get brass => sea(0xffc29c71, 0xffa68161);
  Color get navy => sea(0xff3e667f, 0xff112b41);
  Paint fill(Color color) => Paint()..color = color;
  Paint pen(Color color, double alpha, [double width = 1]) => art._pen(color, alpha, width);
  Paint wash(double top, double bottom, List<Color> colors) => Paint()
    ..shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: colors,
    ).createShader(Rect.fromLTRB(0, top, 1, bottom));

  void at(Offset p, double scale, VoidCallback paint, {double angle = 0}) {
    if (scale <= 0) return;
    c.save();
    c.translate(p.dx, p.dy);
    c.rotate(angle);
    c.scale(scale);
    paint();
    c.restore();
  }

  void depth() {
    final random = math.Random(27);
    for (var i = 0; i < 3; i++) {
      final y = -88 + i * 31.0;
      final ridge = Path()..moveTo(0, y);
      for (var j = 0; j < 8; j++) {
        final u = (j + 1) / 8;
        ridge.quadraticBezierTo(
          w * (u - .071),
          y + 67 * math.sin(u * math.pi) - random.nextDouble() * 30,
          w * u,
          y + 66 * math.sin(u * math.pi) - random.nextDouble() * 28,
        );
      }
      ridge
        ..lineTo(w, inset)
        ..lineTo(0, inset)
        ..close();
      c.drawPath(ridge, fill(navy.withValues(alpha: .28 + i * .13)));
    }
    for (var i = 0; i < 72; i++) {
      final p = Offset(random.nextDouble() * w, -245 + random.nextDouble() * 27);
      c.drawOval(Rect.fromCenter(center: p, width: random.nextDouble() * 33, height: 1.5), fill(foam.withValues(alpha: .23)));
    }
    art._shoal(c, Offset(x - 38, -196), 1.36, .87);
    if (w > 560) {
      art._shoal(c, Offset(w * .25, -95), 1.51, .8);
      art._reef(c, Offset(w * .84, 12), 1.9, .66);
    }
  }

  void foreground(Ornament page) {
    if (page == Ornament.library) {
      final random = math.Random(98);
      for (final edge in [0.0, w]) {
        c.save();
        if (edge > 0) {
          c.translate(w, 0);
          c.scale(-1, 1);
        }
        for (var i = 0; i < 16; i++) {
          final dx = random.nextDouble() * 103, h = random.nextDouble() * 80 + 25;
          c.drawPath(
            Path()
              ..moveTo(dx, 20)
              ..relativeCubicTo(-20, -h * .42, 4, -h * .6, -8, -h)
              ..relativeQuadraticBezierTo(32, h * .39, 8, h),
            fill(sea(0xff117887, 0xff12526e).withValues(alpha: .74)),
          );
        }
        for (final (dx, dy, k) in const [(19.0, 9.0, 1.6), (69.0, 19.0, .96), (7.0, -43.0, 1.07)]) {
          at(Offset(dx, dy), k * (edge == 0 ? .81 : 1), () {
            void branch(Offset root, double angle, double length, int n) {
              final tip = root + Offset.fromDirection(angle, length);
              c.drawPath(
                Path()
                  ..moveTo(root.dx, root.dy)
                  ..quadraticBezierTo(root.dx, root.dy - length * .6, tip.dx, tip.dy),
                pen(Color.lerp(art._coral, const Color(0xffffdbc0), n * .14)!, .72, 3.6 - n * .66),
              );
              if (n < 4) {
                for (final sign in [-1, 1]) {
                  branch(tip, angle + sign * (.28 + random.nextDouble() * .57), length * .78, n + 1);
                }
              } else {
                c.drawCircle(tip, 1.1, fill(foam.withAlpha(154)));
              }
            }

            branch(Offset.zero, -1.37, 22, 0);
          });
        }
        art._bubbles(c, const Offset(48, -117), .95);
        art._shoal(c, const Offset(94, -24), .85, .91);
        c.restore();
      }
    } else if (page == Ornament.settings) {
      _station();
    }
  }

  void shore(double depth) {
    final random = math.Random(271);
    double rnd() => random.nextDouble();
    final sand = sea(0xffe6d2af, 0xff274660);
    final seaGreen = sea(0xff8ecbc9, 0xff215b70);
    c.drawRect(
      Rect.fromLTRB(0, -depth, w, inset),
      wash(-depth, 30, [seaGreen.withAlpha(0), seaGreen.withAlpha(63), seaGreen.withAlpha(174), seaGreen, sand]),
    );
    final line = Path()
      ..moveTo(-5, -75)
      ..cubicTo(w * .17, -162, w * .47, -94, w * .61, -161)
      ..quadraticBezierTo(w * .72, -221, w + 6, -196);
    final beach = Path.from(line)
      ..lineTo(w + 6, inset)
      ..lineTo(-5, inset)
      ..close();
    final shallows = Color.lerp(seaGreen, sand, .72)!;
    c.drawPath(beach, wash(-202, 50, [seaGreen, shallows, sand, sea(0xfff6e9d1, 0xff182c47)]));
    c.save();
    c.clipPath(beach);
    for (var i = 0; i < 630; i++) {
      final p = Offset(rnd() * w, rnd() * (inset + 205) - 205);
      c.drawOval(
        Rect.fromCenter(center: p, width: .6 + rnd() * 3, height: 1),
        fill((i.isEven ? navy : foam).withValues(alpha: .18)),
      );
    }
    for (var i = 0; i < 13; i++) {
      c.drawPath(line.shift(Offset(0, 38 + i * 12)), pen(foam, .14, .8));
    }
    c.restore();
    for (final d in [0.0, -20.0, -47.0]) {
      c.drawPath(line.shift(Offset(0, d)), pen(foam, d == 0 ? .73 : .22, d == 0 ? 2.5 : 1));
    }
    final crest = line.computeMetrics().first;
    for (var i = 0; i < 230; i++) {
      final p = crest.getTangentForOffset(rnd() * crest.length)!.position + Offset(0, 3 - rnd() * 16);
      c.drawCircle(p, rnd() * 2.1, fill(foam.withValues(alpha: rnd() * .88)));
      if (art.dark && i % 6 == 0) art._glow(c, p, 7, const Color(0x627bfffc));
    }
    for (var i = 0; i < 7; i++) {
      final u = i / 6;
      final p = Offset(x - 178 + u * 166, -24 - 89 * u + (i.isEven ? -7 : 7));
      at(p, 1 - u * .46, () {
        if (i.isOdd) c.scale(-1, 1);
        final print = Path()
          ..moveTo(-5, -6)
          ..cubicTo(-7, -14, 8, -15, 7, -5)
          ..cubicTo(6, 1, 1, 2, 4, 8)
          ..cubicTo(6, 17, -4, 16, -4, 10)
          ..close();
        for (var j = 0; j < 5; j++) {
          print.addOval(Rect.fromCircle(center: Offset(5 - j * 2.95, -16 + j * j * .32), radius: 1.98 - j * .21));
        }
        c.drawPath(print.shift(const Offset(0, 1.6)), fill(foam.withValues(alpha: .71)));
        c.drawPath(print, fill(sea(0xffbd8e62, 0xff649eac)));
      }, angle: .83);
    }
    for (final (dx, y, k) in const [(-142.0, -71.0, .42), (166.0, -143.0, .51), (6.0, -13.0, .38)]) {
      art._shell(c, Offset(x + dx, y), k, .95);
    }
    for (final p in [Offset(x + 126, -28), Offset(x - 111, -19)]) {
      at(p, p.dx > x ? 1 : .64, () {
        final star = Path()..moveTo(0, -23);
        for (var i = 1; i <= 5; i++) {
          final tip = Offset.fromDirection(math.pi * (i * .4 - .5), 23);
          star.quadraticBezierTo(0, 0, tip.dx, tip.dy);
        }
        c.drawPath(star, pen(art._coral, 1, 4));
        c.drawPath(star, fill(art._coral));
        for (var i = 0; i < 5; i++) {
          c.drawCircle(Offset.fromDirection(math.pi * (i * .4 - .5), 9), 1.3, fill(foam));
        }
      }, angle: .34);
    }
  }

  void _chest() {
    final wood = sea(0xff98765c, 0xff674c41);
    final lid = RRect.fromRectAndRadius(const Rect.fromLTWH(-53, -48, 106, 47), const Radius.circular(16));
    c.drawRRect(lid, wash(-48, -9, [brass, wood]));
    c.drawRect(const Rect.fromLTWH(-53, -22, 106, 51), fill(wood));
    for (final y in [-24.0, -17.0, 25.0]) {
      c.drawLine(Offset(-54, y), Offset(54, y), pen(brass, .91, 4));
    }
    for (final x in [-38.0, 38.0]) {
      c.drawLine(Offset(x, -44), Offset(x, 26), pen(brass, 1, 7));
    }
    c.drawRect(const Rect.fromLTWH(-9, -26, 18, 21), fill(brass));
    c.drawCircle(const Offset(0, -17), 3, fill(navy));
    art._shell(c, const Offset(-58, 28), .72, .83);
  }

  void _station() {
    final center = Offset(x, -74);
    final rim = Rect.fromCircle(center: center, radius: 174);
    final metal = wash(-255, 6, [brass, const Color(0xff845e49), const Color(0xffe3c598), brass]);
    final wall = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Rect.fromLTRB(0, -306, w, inset))
      ..addOval(rim);
    c.save();
    c.clipRect(Rect.fromLTRB(0, -306, w, inset));
    c.drawPath(
      wall,
      wash(-306, 0, [navy.withAlpha(0), navy.withAlpha(40), navy.withAlpha(182), sea(0xff49727b, 0xff173149)]),
    );
    c.drawCircle(
      center,
      174,
      metal
        ..style = PaintingStyle.stroke
        ..strokeWidth = 11,
    );
    for (final r in [166.0, 180.0]) {
      c.drawCircle(center, r, pen(navy, .62, 1.4));
    }
    for (var i = 0; i < 24; i++) {
      final p = center + Offset.fromDirection(i * math.pi / 12, 174);
      c.drawCircle(p, 2.4, fill(navy));
      c.drawCircle(p - const Offset(.6, .8), 1.6, fill(brass));
    }
    c.drawArc(rim.deflate(21), 3.47, .96, false, pen(foam, .23, 7));
    c.drawArc(rim.deflate(29), 3.73, .64, false, pen(foam, .43, 1.5));
    c.restore();
    if (w > 550) {
      for (final side in [-1, 1]) {
        art._bubbles(c, Offset(x + side * 223, -108), .48);
      }
    }
    final lip = Path()
      ..moveTo(0, -43)
      ..quadraticBezierTo(x, -12, w, -43);
    final desk = Path.from(lip)
      ..lineTo(w, inset)
      ..lineTo(0, inset)
      ..close();
    c.drawPath(desk, wash(-44, 30, [brass, navy, sea(0xff16515e, 0xff112338)]));
    c.drawPath(lip, pen(brass, .9, 2));
    at(lamp, 1, () {
      final bulb = RRect.fromRectAndRadius(const Rect.fromLTWH(-17, -24, 34, 50), const Radius.circular(13));
      c.drawRRect(bulb, wash(-24, 26, [const Color(0xffffbd5f), const Color(0xfffff7bd), brass]));
      c.drawRRect(bulb, pen(brass, 1, 4));
      c.drawArc(const Rect.fromLTWH(-11, -42, 22, 25), math.pi, math.pi, false, pen(brass, 1, 3));
      for (final dx in [-10.0, 10.0]) {
        c.drawLine(Offset(dx, -25), Offset(dx, 27), pen(navy, .85, 2));
      }
      for (final dy in [-28.0, 28.0, 40.0]) {
        c.drawRRect(
          RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, dy), width: 44, height: 9), const Radius.circular(3)),
          fill(brass),
        );
      }
      art._glow(c, Offset.zero, 67, const Color(0xbaffbb55));
    });
  }
}
