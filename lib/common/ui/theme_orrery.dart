part of 'landscape.dart';

/// 星仪的远景在导航上沿对齐。主景物相对观测台中心定位，宽屏只延展天空。
class _Orrery {
  final _Scenery art;
  final Canvas c;
  _Orrery(this.art, this.c);

  static const gold = Color(0xffffd68b), ivory = Color(0xffffefc9), copper = Color(0xff98512c);
  static const blue = Color(0xff252451), enamel = Color(0xff383775);
  Color get brass => tone(0xffab805b, 0xffdab980);
  Color get gleam => tone(0xffc39154, 0xfffbe0a9);
  Color tone(int day, int night) => Color(art.dark ? night : day);
  Paint fill(Color color) => Paint()..color = color;
  Paint line(Color color, [double width = 1]) => art._pen(color, color.a, width);
  Paint gradient(double y, double end, List<Color> colors) => Paint()
    ..shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: colors,
    ).createShader(Rect.fromLTRB(0, y, 1, end));
  Paint metal(double top, double bottom) => gradient(top, bottom, [brass, tone(0xffedd8b7, 0xffbc9270), brass]);
  void bar(double x, double y, double w, double h, Paint paint, [double r = 2]) =>
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)), paint);
  void at(Offset p, VoidCallback draw, {double scale = 1, double angle = 0}) {
    if (scale <= 0) return;
    c.save();
    c.translate(p.dx, p.dy);
    c.rotate(angle);
    c.scale(scale);
    draw();
    c.restore();
  }

  void star(Offset p, double r) {
    art._glow(c, p, r * 2.2, gold.withValues(alpha: .52));
    art._star(c, p, r, gleam);
    c.drawCircle(p, r * .19, fill(Colors.white));
  }

  void paint(Size size, {_Cut? cut, double t = 0}) {
    final k = math.min(1.62, math.min(size.width / 390, (size.height - art.bottomInset) / 445));
    if (k <= 0) return;
    final w = size.width / k;
    c.save();
    c.clipRect(Offset.zero & size);
    c.translate(0, size.height - art.bottomInset);
    c.scale(k);
    final x = w * (w > 610 ? .56 : .5);
    if (cut == null) _sky(w, art.bottomInset / k, x);
    if (art.layer == null) {
      c.save();
      c.translate(x, 0);
      _story(cut, t);
      c.restore();
      // 近景向导航下沿淡出，保留纸面原色。
      final haze = tone(0xfff9f6f3, 0xff1d1b32);
      c.drawRect(
        Rect.fromLTRB(0, -304, w, art.bottomInset / k),
        gradient(-304, 18, [haze.withAlpha(0), haze.withAlpha(51), haze.withAlpha(72), haze.withAlpha(130)]),
      );
    }
    c.restore();
  }

  void _sky(double w, double inset, double x) {
    final home = art.ornament == Ornament.home;
    final atlas = art.ornament == Ornament.footprints;
    art._stardust(c, w, 258);
    if (art.ornament == Ornament.settings) {
      _moonlight(w, x, inset);
      return;
    }
    final random = math.Random(21);
    double rand() => random.nextDouble();
    if (home) {
      final sun = Offset(x + 103, -163);
      art._glow(c, sun, 108, gold.withAlpha(108));
      final disc = Path()..addOval(Rect.fromCircle(center: sun, radius: 22));
      c.drawPath(
        art.dark ? Path.combine(PathOperation.difference, disc, disc.shift(const Offset(-9, -5))) : disc,
        fill(art.dark ? ivory : const Color(0xfff7c999)),
      );
      for (var j = 0; j < 3; j++) {
        final y = -110 + j * 33.0;
        final path = Path()..moveTo(0, y);
        for (var i = 0; i < 30; i++) {
          path.lineTo(w * (i + 1) / 30, y - 42 * rand() + 25 * math.sin(i * .35));
        }
        path
          ..lineTo(w, inset)
          ..lineTo(0, inset)
          ..close();
        c.drawPath(path, fill(tone(0xff887ead, 0xff59567f).withValues(alpha: .08 + j * .065)));
      }
      for (var j = 0; j < 3; j++) {
        final cloud = Path();
        for (var i = 0; i < w / 19; i++) {
          final dx = i * 19.0;
          final y = -95 + 39 * j + 14 * math.sin(dx / 61 + j * 2);
          cloud.addOval(Rect.fromCenter(center: Offset(dx, y), width: 46 + rand() * 86, height: 18 + rand() * 41));
        }
        final shade = tone(0xfffff9e7, 0xff9386bc);
        c.drawPath(cloud, gradient(-124 + 39.0 * j, -70 + 39.0 * j, [shade.withAlpha(113), shade.withAlpha(8)]));
      }
      final deck = Path()
        ..moveTo(x - 21, -59)
        ..lineTo(x + 176, inset + 40)
        ..lineTo(x - 218, inset + 40)
        ..close();
      c.drawPath(deck, gradient(-67, 31, [brass, blue]));
      for (int j = -9; j <= 9; j++) {
        c.drawLine(Offset(x - 21, -60), Offset(x - 21 + j * 21, inset + 37), line(brass.withAlpha(154), .83));
      }
      for (int side in [-1, 1]) {
        for (int j = 0; j < 8; j++) {
          final f = j / 7;
          final p = Offset(x - 21 + side * 196 * f, -60 + f * (inset + 98));
          c.drawLine(p, p - Offset(0, 19 + 24 * f), line(brass, 2 + 3 * f));
          c.drawCircle(p - Offset(0, 19 + 24 * f), 3 + f * 3, fill(gold));
        }
        c.drawLine(Offset(x - 21, -79), Offset(x - 21 + side * 196, inset - 5), line(gleam, 3));
      }
      at(Offset(x - 21, -6), () {
        c.scale(1, .31);
        _ticks(71, 64, 0);
        star(Offset.zero, 43);
      });
    } else {
      // 星云沿航线聚集，远处疏，亮星周围留出暗部。
      final count = (w * .88).round();
      for (var i = 0; i < count; i++) {
        final u = rand();
        final y = atlas ? -49 - 161 * u + 34 * math.sin(u * 6.28) : -122 + 62 * math.cos(u * 5.6);
        final p = Offset(w * u, y + (rand() + rand() - 1) * 102);
        if (i % 17 == 0) {
          art._glow(c, p, 38 + rand() * 57, (i.isEven ? const Color(0xffe59cd3) : gold).withAlpha(38));
        }
        c.drawCircle(p, rand() * 1.2 + .2, fill(gleam.withValues(alpha: .15 + rand() * .5)));
      }
      if (atlas) {
        final river = Path()..moveTo(x - 82, inset + 30);
        for (int i = 0; i <= 96; i++) {
          final p = Offset(x, 0) + _plate(i / 96);
          river.lineTo(p.dx, p.dy);
        }
        for (final width in [132.0, 94.0, 52.0, 21.0]) {
          c.drawPath(river, line(tone(0xff737aa9, 0xff546092).withAlpha(50), width)..strokeCap = StrokeCap.round);
        }
        for (int j = -6; j <= 6; j++) {
          c.drawPath(river.shift(Offset(j * 9, j * 1.4)), line((j.isEven ? ivory : brass).withAlpha(139), .64));
        }
        for (int i = 0; i < 275; i++) {
          final p = _plate(rand()) + Offset(x + rand() * 150 - 75, rand() * 32 - 16);
          if (i % 19 == 0) {
            star(p, 5);
          } else {
            c.drawCircle(p, rand() * 1.4, fill(ivory));
          }
        }
        at(Offset(x - 133, -21), () {
          c.drawArc(const Rect.fromLTWH(-68, -68, 136, 136), .49, 1.61, false, line(brass, 6));
          for (int i = 0; i < 3; i++) {
            c.drawLine(Offset.zero, Offset.fromDirection(.49 + i * .805, 72), line(brass, 4));
          }
          c.drawCircle(Offset.zero, 8, fill(gold));
        }, angle: -.26);
        art._trail(c, Offset(x - 152, -218), 86, .53);
      } else {
        art._constellation(c, Offset(x - 168, -202), .83);
        art._constellation(c, Offset(x + 74, -158), .65);
        for (final (dx, dy) in const [(-145.0, -73.0), (147.0, -132.0), (-125.0, -206.0)]) {
          star(Offset(x + dx, dy), 5);
        }
      }
    }
  }

  void _moonlight(double w, double x, double inset) {
    final glow = tone(0xffefbe8c, 0xff8695d9);
    art._glow(c, Offset(x, -138), 167, glow.withAlpha(97));
    // 水平的星光倒影延伸到导航栏下面。
    final lake = Rect.fromLTRB(0, -66, w, inset);
    final tint = tone(0xffb1bfd9, 0xff596191);
    c.drawRect(lake, gradient(-66, 27, [tint.withAlpha(0), tint.withAlpha(96), tint.withAlpha(27)]));
    final random = math.Random(160);
    for (var i = 0; i < 118; i++) {
      final y = random.nextDouble();
      final spread = i < 72 ? 55 + y * 134 : w;
      final dx = x + (random.nextDouble() - .5) * spread;
      c.drawOval(
        Rect.fromCenter(center: Offset(dx, -48 + y * (48 + inset)), width: random.nextDouble() * 26 + 3, height: 1.2),
        fill((i < 72 ? ivory : art.ink).withAlpha(i < 72 ? 154 : 44)),
      );
    }
    for (final sign in [-1, 1]) {
      final edge = sign < 0 ? 0.0 : w;
      for (var i = 0; i < 3; i++) {
        final y = -84 + 15.0 * i;
        final bank = Path()
          ..moveTo(edge, y - 26)
          ..quadraticBezierTo(edge - sign * w * .1, y - 39, x + sign * 130, y)
          ..quadraticBezierTo(x + sign * 89, y + 14, x + sign * 38, -44 + i * 8)
          ..lineTo(edge, -44 + i * 8);
        c.drawPath(bank, fill(art.ink.withAlpha(24)));
      }
    }
  }
}

extension _OrreryPlaces on _Orrery {
  void subpage(double w) {
    final x = w * .54;
    final scene = art.ornament;
    final t = art.enter;
    final rise = art.approach;
    at(Offset(0, 38 * rise), () => art._stardust(c, w, 205));
    switch (scene) {
      case Ornament.search:
        at(
          Offset(w * .68 - 77 * rise, -86 + 42 * rise),
          () {
            c.drawCircle(Offset.zero, 60, gradient(-60, 60, [_Orrery.blue.withAlpha(205), brass.withAlpha(130)]));
            c.drawLine(const Offset(45, 45), const Offset(113, 113), line(brass, 13));
            at(const Offset(-51, 14), () => art._constellation(c, Offset.zero, .85), scale: .59);
            _ticks(61, 48, .3);
            for (var i = 0; i < 4; i++) {
              final angle = i * math.pi / 2;
              c.drawLine(Offset.fromDirection(angle, 12), Offset.fromDirection(angle, 75), line(brass.withAlpha(146), .85));
            }
            star(Offset.zero, 10);
          },
          scale: .87,
          angle: -.34 + (1 - t) * 1.65,
        );
        art._constellation(c, Offset(w * .13, -38), .57);
      case Ornament.groups:
        at(Offset(x, -26 + 84 * rise), () {
          c.save();
          c.scale(1, .32);
          c.drawCircle(Offset.zero, 147, fill(_Orrery.blue));
          _ticks(148, 96, t * .6);
          _ticks(91, 36, -t);
          for (int j = 0; j < 5; j++) {
            c.drawCircle(Offset.zero, 18 + j * 13, line(gleam.withAlpha(107), 1.3));
          }
          c.restore();
          final tip = Offset(74 + 46 * t, -101);
          c.drawLine(const Offset(141, 0), tip, line(brass, 9));
          c.drawLine(tip, Offset.zero, line(gleam, 4));
          c.drawCircle(tip, 10, metal(-113, -86));
          c.drawCircle(tip, 5, fill(_Orrery.blue));
          c.drawLine(Offset.zero, const Offset(0, -29), line(brass, 3));
          star(Offset.zero, 9 + 8 * art.sway);
        });
      case Ornament.local:
        at(Offset(x, -64 + 63 * rise), () => _atlas(1 - t), scale: .78, angle: -.16 + .34 * rise);
        at(Offset(x + 102 + 58 * (1 - t), -36), () {
          _ticks(37, 32, .4);
          star(Offset.zero, 16);
        }, scale: .84);
      case Ornament.calendar:
        at(Offset(x, -65 + 91 * rise), () => _phases(.24 + .76 * t, art.sway, 35), scale: math.min(.92, w / 450));
      case Ornament.history:
        at(Offset(w * .36, -105 + 88 * rise), () {
          _mount(1);
          c.drawCircle(Offset.zero, 79, gradient(-79, 79, [_Orrery.blue, brass]));
          at(Offset.zero, () {
            art._sphere(c, Offset.zero, 82, .86);
            art._constellation(c, const Offset(-70, 20), .96);
          }, angle: (1 - t) * 1.2);
          c.drawArc(const Rect.fromLTWH(-71, -71, 142, 142), 3.57, .94, false, line(_Orrery.ivory.withAlpha(131), 3));
        });
      case Ornament.analysis:
        art._planet(c, Offset(x, 133 + 72 * rise), 205);
        for (int i = 0; i < 6; i++) {
          final a = (i - 2.5) * .43 * (.15 + t * .85);
          at(Offset(x, -55), () {
            c.drawOval(const Rect.fromLTWH(-39, -134, 78, 146), line(brass, 2));
            art._planet(c, const Offset(0, -134), 8 + i * 1.2);
          }, angle: a);
        }
      case Ornament.detail:
        at(Offset(w * .32, -46 + 84 * rise), () => _orbits(.15, 1 - t, 0), scale: 1.58);
        art._constellation(c, Offset(w * .6, -124), .51 + t * .32);
      case Ornament.series:
        at(Offset(x, -35 + 125 * rise), () {
          for (int j = 0; j < 4; j++) {
            bar(-114 - j * 6, j * 7, 228 + j * 12, 7, metal(j * 7, j * 7 + 7));
          }
          bar(-96, -70, 192, 70, gradient(-70, 0, [_Orrery.blue, brass]));
          for (int j = -4; j <= 4; j++) {
            bar(21 * j - 7, -54, 14, 43, fill(_Orrery.ivory.withAlpha(139)));
          }
          for (int i = -4; i <= 4; i++) {
            bar(i * 21 - 5, -71, 10, 71, metal(-70, 0));
          }
          bar(-107, -78, 214, 10, metal(-78, -68));
          c.drawArc(
            const Rect.fromLTWH(-91, -169, 182, 182),
            math.pi,
            math.pi,
            true,
            gradient(-170, -77, [brass, _Orrery.blue]),
          );
          at(const Offset(0, -78), () {
            c.drawArc(const Rect.fromLTWH(-91, -91, 182, 182), math.pi, .46 * math.pi, false, line(_Orrery.gold, 5));
            c.drawLine(Offset.zero, const Offset(117, -92), line(gleam, 6));
          }, angle: -.72 * (1 - t));
        });
        art._planet(c, Offset(x + 119, -128 - 38 * t), 16);
      default:
        break;
    }
  }
}
