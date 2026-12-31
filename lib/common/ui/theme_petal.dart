part of 'landscape.dart';

/// 花笺共用一套笔触，小空间只画花枝的一截。
class _Petal {
  final _Scenery art;
  final Canvas c;
  final _BridgeFlowers? flowers;
  const _Petal(this.art, this.c, [this.flowers]);
  Color tone(int day, int night) => Color(art.dark ? night : day);
  Color get stem => tone(0xff80514b, 0xffb58780);
  Color get green => tone(0xff738d72, 0xff86a098);
  Color get honey => tone(0xffd59040, 0xffedb773);
  Color get paper => tone(0xfffff7e9, 0xffc4a699);
  Color get plum => tone(0xff874655, 0xff542c41);
  Paint fill(Color color, [double a = 1]) => Paint()..color = color.withValues(alpha: a);
  Paint pen(Color color, double a, [double width = 1]) => art._pen(color, a, width);
  Paint wash(double top, double bottom, List<Color> colors) => Paint()
    ..shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: colors,
    ).createShader(Rect.fromLTRB(0, top, 1, bottom));
  void at(Offset point, VoidCallback draw, {double scale = 1, double angle = 0}) {
    if (scale <= 0) return;
    c.save();
    c.translate(point.dx, point.dy);
    c.rotate(angle);
    c.scale(scale);
    draw();
    c.restore();
  }

  void bar(double x, double y, double w, double h, Paint paint) => c.drawRect(Rect.fromLTWH(x, y, w, h), paint);
  void oval(double x, double y, double rx, double ry, Paint paint) =>
      c.drawOval(Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2), paint);
  void leaf(Offset p, double angle, double length, double a) {
    at(
      p,
      () {
        final shape = Path()
          ..moveTo(0, 0)
          ..cubicTo(-13, -11, -4, -27, 1, -35)
          ..quadraticBezierTo(16, -8, 0, 0);
        c.drawPath(shape, wash(-35, 0, [green.withValues(alpha: a * .49), green.withValues(alpha: a)]));
        c.drawPath(
          Path()
            ..moveTo(0, 0)
            ..quadraticBezierTo(2, -20, 1, -33),
          pen(paper, .63 * a, .8),
        );
        for (var i = 1; i < 4; i++) {
          final y = -i * 6.0;
          c.drawLine(Offset(1, y), Offset(6, y - 6), pen(paper, .38 * a, .6));
        }
      },
      angle: angle,
      scale: length / 35,
    );
  }

  void blossom(Offset p, double r, double a, {double tilt = 0}) {
    at(p, () {
      c.scale(1, 1 - tilt.abs() * .43);
      art._flower(c, Offset.zero, r, a);
      for (var i = 0; i < 9; i++) {
        final point = Offset.fromDirection(i * .698, r * (i.isOdd ? .31 : .45));
        c.drawLine(Offset.zero, point, pen(plum, a * .44, .65));
        c.drawCircle(point, r * .052, fill(honey, a));
      }
    }, angle: tilt);
  }

  void peach(double a) {
    final branch = Path()
      ..moveTo(-10, 112)
      ..cubicTo(39, 39, 81, 68, 115, 20)
      ..quadraticBezierTo(143, -17, 214, -13);
    c.drawPath(branch, pen(stem, .83 * a, 3.4));
    c.drawPath(
      Path()
        ..moveTo(-10, 103)
        ..quadraticBezierTo(13, 48, 96, 39)
        ..quadraticBezierTo(53, 60, -10, 123),
      fill(stem, .76 * a),
    );
    c.drawPath(
      Path()
        ..moveTo(35, 67)
        ..quadraticBezierTo(46, 22, 22, -12)
        ..moveTo(56, 60)
        ..quadraticBezierTo(124, 89, 165, 56)
        ..moveTo(114, 21)
        ..quadraticBezierTo(162, 38, 188, 17)
        ..moveTo(75, 49)
        ..lineTo(70, 10),
      pen(stem, .82 * a, 1.65),
    );
    for (final (x, y, r) in const [
      (34.0, 26.0, -.7),
      (82.0, 47.0, .46),
      (126.0, 8.0, -.7),
      (151.0, 27.0, 1.99),
      (113.0, 71.0, 2.54),
      (44.0, 66.0, 2.85),
      (181.0, -10.0, .82),
    ]) {
      leaf(Offset(x, y), r, 21 + x % 16, a);
    }
    for (final (x, y, r) in const [
      (19.0, 66.0, 17.0),
      (40.0, 44.0, 22.0),
      (23.0, 4.0, 12.0),
      (63.0, 59.0, 12.0),
      (75.0, 22.0, 15.0),
      (112.0, 28.0, 20.0),
      (142.0, 11.0, 14.0),
      (145.0, 68.0, 10.0),
      (175.0, -11.0, 10.0),
    ]) {
      blossom(Offset(x, y), r, a, tilt: math.sin(x) * .84);
    }
    for (final p in const [Offset(212, -13), Offset(188, 17), Offset(165, 56), Offset(70, 10), Offset(98, 76)]) {
      at(p, () {
        oval(2, 0, 8, 4.5, fill(art.rose, a));
        oval(4, -1, 5, 2, fill(paper, .63 * a));
      }, angle: -.5);
    }
  }

  void raceme(Offset p, double length, double a) {
    final purple = tone(0xff8862a1, 0xffb299d4), lilac = tone(0xffe0c7e4, 0xffffd2dc);
    at(p, () {
      c.drawPath(
        Path()
          ..moveTo(0, 0)
          ..quadraticBezierTo(8, 41, -5, 111),
        pen(green, a * .68, 1.2),
      );
      for (var i = 13; i >= 0; i--) {
        final u = i / 13, side = i.isEven ? 1 : -1;
        final twist = math.sin(i * 3.75 + length);
        at(
          Offset(math.sin(u * 4) * 5 + side * (1 - u) * 4, 6 + u * 99 + twist * 2),
          () {
            final drop = Path()
              ..moveTo(0, 0)
              ..cubicTo(-8, 4, -9, 11, -3, 15)
              ..quadraticBezierTo(0, 21, 3, 15)
              ..cubicTo(12, 12, 7, 5, 0, 0);
            c.drawPath(drop, wash(0, 17, [purple.withValues(alpha: a), lilac.withValues(alpha: a * .95)]));
            c.drawPath(drop, pen(purple, a * .48, .6));
            oval(-1, 13, 2.8, 6, fill(purple, .48 * a));
            oval(0, 7, 1.6, 1.3, fill(paper, a));
          },
          scale: 1.12 - .76 * u + .12 * twist,
          angle: -side * (.98 - .8 * u + twist * .26),
        );
      }
    }, scale: length / 112);
  }

  void vine(double a) {
    c.drawPath(
      Path()
        ..moveTo(12, -8)
        ..cubicTo(-60, 36, -109, -10, -202, 56),
      pen(stem, .72 * a, 3),
    );
    for (final (x, y, l) in const [
      (-184.0, 44.0, 56.0),
      (-142.0, 27.0, 84.0),
      (-106.0, 17.0, 63.0),
      (-68.0, 17.0, 128.0),
      (-29.0, 8.0, 89.0),
    ]) {
      raceme(Offset(x, y), l, a);
      leaf(Offset(x, y), -2.23 + math.sin(x) * .42, 23 + l * .14, a);
      leaf(Offset(x + 7, y), -.96 + math.cos(l) * .51, 25 + y * .17, a);
    }
    c.drawPath(
      Path()
        ..moveTo(-138, 24)
        ..cubicTo(-230, 20, -204, 88, -234, 74)
        ..relativeCubicTo(-11, -5, 5, -13, 3, -4),
      pen(green, .67 * a),
    );
  }

  void osmanthus(Offset p, double radius, double a) {
    at(
      p,
      () {
        for (var i = 0; i < 4; i++) {
          c.rotate(math.pi / 2);
          oval(
            0,
            -4.8,
            3.6,
            5.2,
            wash(-10, 0, [tone(0xffffdc86, 0xfffce5aa).withValues(alpha: a), honey.withValues(alpha: a)]),
          );
        }
        c.drawCircle(Offset.zero, 2, fill(stem, a));
      },
      scale: radius / 10,
      angle: p.dx,
    );
  }

  void sprigOfGold(double a) {
    c.drawPath(
      Path()
        ..moveTo(8, -8)
        ..quadraticBezierTo(-55, 64, -192, 67),
      pen(stem, a, 2.4),
    );
    c.drawPath(
      Path()
        ..moveTo(-72, 42)
        ..quadraticBezierTo(-92, 31, -105, 2)
        ..moveTo(-53, 34)
        ..quadraticBezierTo(-42, 62, -62, 90),
      pen(stem, .76 * a, 1.2),
    );
    for (final (x, y, dir, k) in const [
      (-23.0, 20.0, -.62, 1.07),
      (-57.0, 83.0, -2.4, .87),
      (-88.0, 46.0, 2.27, 1.0),
      (-105.0, 4.0, -1.45, .74),
      (-142.0, 61.0, -1.25, .92),
      (-182.0, 66.0, -2.35, .63),
    ]) {
      final p = Offset(x, y);
      leaf(p, dir, 47 * k, a);
      leaf(p, dir + 1.12, 34 * k, a * .92);
      for (var i = 0; i < 7; i++) {
        osmanthus(p + Offset.fromDirection(i * 2.4 + x, 4 + i * k * 1.63), (4 + i % 3.0) * k, a);
      }
    }
  }

  void magnolia(Offset point, double scale, double angle, double a) {
    at(
      point,
      () {
        for (final i in [0, -1, 1, -2, 2]) {
          final petal = Path()
            ..moveTo(0, 0)
            ..cubicTo(-17, -14, -10, -34, 0, -43)
            ..cubicTo(11, -33, 19, -17, 0, 0);
          at(
            Offset.zero,
            () {
              c.drawPath(
                petal,
                wash(-43, 0, [
                  tone(0xfffffff9, 0xfff8ebce).withValues(alpha: a),
                  tone(0xfffff0dc, 0xffd9bec0).withValues(alpha: a),
                  tone(0xffdcac95, 0xffa77d95).withValues(alpha: a),
                ]),
              );
              c.drawPath(petal, pen(stem, a * .42, .72));
              c.drawPath(
                Path()
                  ..moveTo(0, -2)
                  ..quadraticBezierTo(4, -17, 0, -37),
                pen(Colors.white, .6 * a, .86),
              );
            },
            scale: 1 - i.abs() * .15,
            angle: i * .48,
          );
        }
        for (var i = -3; i <= 3; i++) {
          c.drawLine(Offset.zero, Offset(i * 1.35, -11 + i.abs() * 2), pen(honey, a, 1.35));
        }
      },
      scale: scale,
      angle: angle,
    );
  }

  void jadeBranch(double a) {
    c.drawPath(
      Path()
        ..moveTo(7, -123)
        ..cubicTo(-88, -97, -80, -36, -224, -3),
      pen(stem, .83 * a, 4),
    );
    c.drawPath(
      Path()
        ..moveTo(-69, -76)
        ..quadraticBezierTo(-97, -84, -132, -119)
        ..moveTo(-141, -29)
        ..lineTo(-180, -46),
      pen(stem, a * .89, 2),
    );
    for (final (x, y, r) in const [
      (-25.0, -108.0, 1.83),
      (-74.0, -71.0, 1.76),
      (-95.0, -83.0, -1.4),
      (-128.0, -38.0, 1.8),
      (-152.0, -27.0, -2.2),
      (-188.0, -14.0, -1.49),
    ]) {
      leaf(Offset(x, y), r, 40 + x % 17, a);
    }
    magnolia(const Offset(-44, -99), .98, .13, a);
    magnolia(const Offset(-128, -115), .72, -.68, a);
    magnolia(const Offset(-109, -49), 1.17, -.14, a);
    magnolia(const Offset(-177, -45), .79, -.54, a);
  }

  void sprig(Ornament purpose, double a) {
    switch (purpose) {
      case Ornament.library || Ornament.groups || Ornament.storage || Ornament.local || Ornament.layout:
        c.drawPath(
          Path()
            ..moveTo(0, -29)
            ..quadraticBezierTo(-40, -42, -87, -9),
          pen(green, .73 * a),
        );
        for (final (x, y, k) in const [(-16.0, -31.0, 37.0), (-39.0, -29.0, 27.0), (-65.0, -21.0, 21.0)]) {
          leaf(Offset(x, y), -2.1, 18, a);
          raceme(Offset(x, y), k, a);
        }
      case Ornament.footprints ||
          Ornament.calendar ||
          Ornament.week ||
          Ornament.analysis ||
          Ornament.history ||
          Ornament.time ||
          Ornament.ranking ||
          Ornament.bookmark:
        at(const Offset(8, -32), () => sprigOfGold(a), scale: .39, angle: .02);
      case Ornament.settings || Ornament.account || Ornament.appearance || Ornament.backup || Ornament.series:
        at(const Offset(10, 14), () => jadeBranch(a), scale: .39);
      default:
        at(const Offset(5, 5), () {
          c.scale(-1, -1);
          peach(a);
        }, scale: .45);
    }
  }

  void navigation(double w, double h, bool tab) {
    if (tab) {
      at(Offset(w - 4, -9), () => sprig(art.ornament, .88), scale: .28);
      leaf(Offset(9, -h * .29), .3, 10, .5);
    } else {
      at(const Offset(4, 2), () {
        c.scale(1, -1);
        peach(.38);
      }, scale: .25);
      at(Offset(w, 6), () => jadeBranch(.37), scale: .21);
      for (var i = 1; i < 9; i++) {
        osmanthus(Offset(w * i / 10, -3 - 4 * math.sin(i)), 2.7, .58);
      }
    }
  }

  void detail(double w, double h, bool series) {
    final bud = 1 - art.enter;
    if (series) {
      at(Offset(w + 6, -h + 7), () => vine(.35), scale: math.min(w / 720, .86) * (1 - .7 * art.approach));
      for (int i = 0; i < 5; i++) {
        final u = _beat(art.arrival, i * .084, .6 + i * .084);
        final x = w * (.3 + i * .118);
        bar(x, -84, 3, 84, fill(stem, .38));
        bar(x - 11, -87, w * .12 + 16, 4, fill(stem, .48));
        if (u > 0) raceme(Offset(x - 7, -85), 79 * u, .69);
      }
      at(Offset(w + 5, 2), () => jadeBranch(.73), scale: 1.12 - .77 * bud, angle: art.sway * .11);
      at(Offset(-55 * bud, -108), () {
        c.scale(-1, 1);
        vine(.54);
      }, scale: .87);
    } else {
      at(Offset(-6, -h + 18), () => peach(.28), scale: math.min(w / 750, .83) * (1 - .7 * art.approach));
      at(Offset(-12 - 35 * bud, 7), () {
        c.scale(1, -1);
        peach(.74);
      }, scale: .94 - .53 * bud, angle: .18 * art.sway);
      at(Offset(w - 46 + 92 * art.approach, -16), () {
        for (final radius in [101.0, 108.0]) {
          c.drawCircle(Offset.zero, radius, pen(stem, .61, 2));
        }
        for (int i = 0; i < 3; i++) {
          bar(-93 + i * 9, -44 - i * 14, 2, 74 + i * 14, fill(stem, .54));
        }
      });
      for (int i = 0; i < 9; i++) {
        final u = _beat(art.arrival, i * .044, .64 + i * .044);
        _drift(c, Offset(w * .32 + i * 17 + 23 * math.sin(u * 6 + i), -166 + u * 143), u, .8 + i + u * 3, art.rose);
      }
    }
  }
}

/// 纸页与翻页背面的角花沿用首页的花形，避开正文和页脚。
void paintFlowerCorner(Canvas canvas, bool dark) {
  final garden = _Petal(_Scenery(BookTheme.petal, dark, _Scene.mark), canvas);
  garden.leaf(const Offset(38, 33), -.46, 23, .86);
  garden.leaf(const Offset(88, 19), 1.20, 24, .8);
  garden.leaf(const Offset(21, 57), 2.9, 18, .78);
  garden.raceme(const Offset(17, 67), 33, .87);
  garden.blossom(const Offset(37, 34), 13, .96);
  garden.blossom(const Offset(60, 19), 8, .9, tilt: .56);
  garden.magnolia(const Offset(74, 42), .49, .74, .91);
  for (final p in const [Offset(42, 82), Offset(35, 74), Offset(109, 18), Offset(118, 14), Offset(51, 39)]) {
    garden.osmanthus(p, 5.1, .93);
  }
}
