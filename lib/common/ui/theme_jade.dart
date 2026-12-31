part of 'landscape.dart';

/// 一溪入画。远山铺满窗口，松石和楼阁按导航上沿等比定位。
class _Jade {
  final _Scenery art;
  final Canvas c;
  const _Jade(this.art, this.c);

  Color tone(int day, int night) => Color(art.dark ? night : day);
  Color get forest => tone(0xff385f57, 0xff102b38);
  Color get jade => tone(0xff608d83, 0xff497681);
  Color get rock => tone(0xff817f6c, 0xff354e5b);
  Color get haze => tone(0xfffffbf0, 0xff8db3bd);
  Color get lime => tone(0xff9a9b65, 0xff567461);
  Color get maple => tone(0xffb95831, 0xffe49b63);
  Color get light => tone(0xffef995f, 0xffffda91);
  Paint fill(Color color, [double alpha = 1]) => Paint()..color = color.withValues(alpha: alpha);
  Paint pen(Color color, double alpha, [double width = 1]) => art._pen(color, alpha, width);
  Paint wash(double top, double bottom, List<Color> colors) => Paint()
    ..shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: colors,
    ).createShader(Rect.fromLTRB(0, top, 1, bottom));

  void at(Offset p, double scale, VoidCallback draw, {double angle = 0}) {
    if (scale <= 0) return;
    c.save();
    c.translate(p.dx, p.dy);
    c.rotate(angle);
    c.scale(scale);
    draw();
    c.restore();
  }

  void oval(Offset p, double rx, double ry, Paint brush) =>
      c.drawOval(Rect.fromCenter(center: p, width: rx * 2, height: ry * 2), brush);
  void ripples(Offset p, double r, double alpha) {
    for (final factor in [.66, .86, 1.0]) {
      final rect = Rect.fromCenter(center: p, width: 2 * r * factor, height: r * .32 * factor);
      c.drawArc(rect, .14, 2.65, false, pen(art.ink, alpha * (1.25 - factor), .9));
      c.drawArc(rect, 3.54, 2.38, false, pen(haze, alpha * .85, 1.2));
    }
  }

  void paint(Size size, {_Cut? cut, double t = 0}) {
    final k = art.homeScale(size);
    if (k <= 0) return;
    final w = size.width / k, inset = art.bottomInset / k;
    final left = inset > 0
        ? 0.0
        : math.min(w * .22, (isDesktop ? (size.width >= 1060 ? 212 : 76) : (size.width >= 900 ? 160 : 76)) / k);
    final center = (w + left) / 2;
    c.save();
    c.clipRect(Offset.zero & size);
    c.translate(0, size.height - art.bottomInset);
    c.scale(k);
    if (cut == null) {
      if (art.layer != _HomeLayer.objects) _distance(w, center, inset);
      if (art.layer != _HomeLayer.room) _shore(w, center, inset, left);
    }
    if (art.layer == null) _movement(w, center, cut, t);
    c.restore();
  }

  void _distance(double w, double x, double inset) {
    final scene = art.ornament;
    final home = scene == Ornament.home && art.scene == _Scene.page,
        creek = scene == Ornament.footprints,
        spring = scene == Ornament.settings;
    final y = creek
        ? -183.0
        : spring
        ? -86.0
        : -65.0;
    final sun = Offset(x + 82, -188);
    if (home) {
      art._glow(c, sun, 107, light.withAlpha(65));
      c.drawCircle(sun, 13, fill(light, .78));
      at(Offset(x - 94, -124), .87, () => _crane(c, art.dark, _Crane.near));
      at(Offset(x + 16, -162), .45, () => _crane(c, art.dark, _Crane.far));
    }
    final rng = math.Random(scene.index + 91);
    double rand() => rng.nextDouble();
    // 远岸几层墨色在山脚淡出，山脊按固定种子起伏，不随切换抖动。
    for (var j = 0; j < 4; j++) {
      final height =
          (creek
              ? 74.0
              : home
              ? 127.0
              : 151.0) *
          (1 - j * .18);
      final base = y - 32 + j * 11;
      final path = Path()..moveTo(-1, base);
      var rough = 0.0;
      final steps = (w / 3).ceil();
      for (var i = 0; i <= steps; i++) {
        final u = i / steps;
        rough = rough * .79 + (rand() - .5) * .048;
        final roll =
            .54 +
            .19 * math.sin(8 * u + 2 * j + scene.index) +
            .14 * math.cos(u * 17 - j) +
            .06 * math.sin(u * 32 + j) +
            .026 * math.sin(u * 80);
        final dy = base - height * (roll + rough);
        path.lineTo(w * u, dy);
      }
      path
        ..lineTo(w, base)
        ..close();
      final color = Color.lerp(jade, art.dark ? haze : forest, .14 * j)!;
      c.drawPath(
        path,
        wash(base - height, base, [color.withAlpha(48 + 12 * j), color.withAlpha(38 + 11 * j), color.withAlpha(0)]),
      );
      if (!creek) {
        c.save();
        c.clipPath(path);
        for (var i = 0; i < w * .54; i++) {
          final p = Offset(w * rand(), base - height * rand());
          c.drawLine(p, p + Offset(-11 * rand(), height * rand() * .39), pen(color, .038, .4 + rand() * 1.5));
        }
        c.restore();
      }
    }
    final lake = Rect.fromLTRB(0, y, w, inset);
    final water = tone(0xff75b1ab, 0xff43768b);
    c.drawRect(lake, wash(y, inset, [water.withAlpha(creek ? 0 : 24), water.withAlpha(creek ? 83 : 42), jade.withAlpha(51)]));
    if (home) _waterLight(c, lake, sun.dx, light);
    for (var i = 0; i < w * .38; i++) {
      final p = Offset(rand() * w, y + rand() * (inset - y));
      oval(p, 2 + rand() * 16, .24 + rand() * .54, fill(i.isEven ? haze : jade, .08 + rand() * .25));
    }
    if (scene == Ornament.library) {
      final house = Offset(x + 75, -49);
      art._glow(c, house, 72, light.withAlpha(art.dark ? 60 : 30));
      for (var i = 0; i < 31; i++) {
        oval(house + Offset(64 * rand() - 32, rand() * 53), 2 + rand() * 11, .74, fill(light, .14 + rand() * .45));
      }
    }
    if (spring) {
      final left = x - 132;
      for (int j = 0; j < 3; j++) {
        _stone(Offset(left - 34 + j * 23, -136 - j * 8), 43 - j * 3, j, .52);
      }
      for (var i = 0; i < 24; i++) {
        final dx = left + rand() * 46;
        c.drawPath(
          Path()
            ..moveTo(dx - 39, -184)
            ..relativeCubicTo(72, 0, 7, 59, 44 + rand() * 18, 113),
          pen(haze, .08 + rand() * .15, rand() * 2),
        );
      }
      art._glow(c, Offset(left + 23, -69), 74, haze.withAlpha(86));
    }
  }

  void _shore(double w, double x, double inset, double left) {
    switch (art.ornament) {
      case Ornament.home:
        _bank(0, -30, left + math.min((x - left) * .82, 226));
        pine(Offset(left + 25, -56), .87);
        pine(Offset(left + 77, -42), .52);
        reeds(Offset(left + 8, -11), .57);
      case Ornament.library:
        final hall = Offset(x + 74, -76);
        _bank(w, -47, -(w - hall.dx + 96));
        for (final (dx, k) in const [(-68.0, .54), (-45.0, .86), (61.0, 1.07), (87.0, .74)]) {
          pine(hall + Offset(dx, 19), k);
        }
        at(hall, 1.22, _hall);
        for (var i = 0; i < 47; i++) {
          final p = hall + Offset(49 * math.sin(i * 2.38), 45 + i * .91);
          oval(p, 4 + 3 * math.cos(i), .7, fill(light, .39));
        }
        _pineBough(w, left);
        reeds(Offset(w - 8, -23), .83);
      case Ornament.footprints:
        _brook(w, x, inset, left);
      case Ornament.settings:
        _bank(0, -19, left + math.min((x - left) * .58, 162));
        _bamboo(w);
        _spout(x, w);
      default:
        break;
    }
  }

  void _bank(double edge, double y, double width) {
    final path = Path()
      ..moveTo(edge, y)
      ..relativeLineTo(0, -48)
      ..relativeCubicTo(width * .24, -11, width * .36, 28, width * .59, 27)
      ..relativeQuadraticBezierTo(width * .26, 1, width * .41, 21)
      ..relativeQuadraticBezierTo(-width * .36, 7, -width, 0);
    c.drawPath(path, wash(y - 54, y, [jade.withAlpha(144), forest.withAlpha(196)]));
    final rng = math.Random(47);
    for (var i = 0; i < 13; i++) {
      final u = rng.nextDouble();
      _stone(Offset(edge + width * u * .83, y - u * 6), 12 + 23 * rng.nextDouble(), i, .76);
    }
  }

  void _hall() {
    final wall = tone(0xff886854, 0xff41373a);
    for (var level = 0; level < 2; level++) {
      final y = -34.0 * level;
      final r = 43.0 - level * 7;
      c.drawRect(Rect.fromLTRB(-r, y - 32, r, y + 2), fill(wall));
      final glass = art.dark ? const Color(0xffffcd7b) : const Color(0xffefcc9a);
      for (int i = -4; i <= 4; i++) {
        final dx = i * r * .205;
        c.drawRect(Rect.fromLTWH(dx - r * .08, y - 26, r * .16, 18), fill(glass, i.isOdd ? .65 : .86));
        c.drawLine(Offset(dx, y - 26), Offset(dx, y - 8), pen(wall, .74, .75));
      }
      for (final dy in [-22.0, -4.0, 0.0]) {
        c.drawLine(Offset(-r - 5, y + dy), Offset(r + 5, y + dy), pen(forest, .95, 1.8));
      }
      final roof = Path()
        ..moveTo(-r - 16, y - 38)
        ..quadraticBezierTo(-r * .52, y - 31, -r * .48, y - 51)
        ..relativeLineTo(.96 * r, 0)
        ..quadraticBezierTo(r * .52, y - 31, r + 16, y - 38)
        ..quadraticBezierTo(r + 7, y - 28, 0, y - 30)
        ..quadraticBezierTo(-r - 7, y - 28, -r - 16, y - 38);
      c.drawPath(roof, fill(forest));
      c.drawPath(roof, pen(haze, .44, .72));
      for (int i = -7; i <= 7; i++) {
        final dx = i * r * .132;
        c.drawLine(Offset(dx, y - 7), Offset(dx, y), pen(haze, .65, .84));
      }
      if (art.dark) art._glow(c, Offset(0, y - 14), 48, light.withAlpha(65));
      for (var j = -8; j <= 8; j++) {
        c.drawLine(Offset(j * r * .057, y - 49), Offset(j * r * .136, y - 33), pen(haze, .25, .75));
      }
      c.drawLine(Offset(-r * .57, y - 51), Offset(r * .57, y - 51), pen(jade, 1, 2));
    }
    for (var j = 0; j < 3; j++) {
      c.drawRect(Rect.fromLTWH(-24 - j * 4, 3 + j * 3, 48 + j * 8, 3), fill(rock));
    }
    if (art.dark) art._glow(c, const Offset(0, -28), 51, light.withAlpha(90));
  }

  void _pineBough(double w, double left) {
    final reach = left + math.min((w - left) * .38, 215.0);
    final limb = Path()
      ..moveTo(-5, -108)
      ..cubicTo(left + 26, -150, left + 19, -226, reach, -206);
    final curve = limb.computeMetrics().first;
    for (var i = 0; i < 16; i++) {
      final start = curve.getTangentForOffset(i / 16 * curve.length)!.position;
      final end = curve.getTangentForOffset((i + 1) / 16 * curve.length)!.position;
      c.drawLine(start, end, pen(forest, .82, 13 - i * .74));
      if (i < 4 || i.isOdd) continue;
      final tip = start + Offset(22 + 17 * math.sin(i), i % 4 == 0 ? 28 : -23);
      c.drawPath(
        Path()
          ..moveTo(start.dx, start.dy)
          ..quadraticBezierTo(start.dx + 10, start.dy, tip.dx, tip.dy),
        pen(forest, .82, 2.4),
      );
      _needles(tip, 22 + i % 3 * 6, .76);
    }
    _needles(Offset(reach, -206), 30, .85);
  }

  void pine(Offset p, double k, [double a = 1]) {
    at(p, k, () {
      final trunk = Path()
        ..moveTo(0, 0)
        ..cubicTo(10, -41, -12, -47, 11, -96);
      final curve = trunk.computeMetrics().first;
      c.drawPath(trunk, pen(forest, a, 2.8));
      c.drawPath(curve.extractPath(0, curve.length * .45), pen(forest, a, 4.6));
      for (var j = 0; j < 7; j++) {
        final root = curve.getTangentForOffset(curve.length * (.24 + j * .112))!.position;
        final dx = (j.isOdd ? -1 : 1) * (33.0 - j * 2.6);
        final tip = root + Offset(dx, -8 - 5 * math.cos(j * 2));
        c.drawPath(
          Path()
            ..moveTo(root.dx, root.dy)
            ..relativeQuadraticBezierTo(dx * .53, 3, dx, tip.dy - root.dy),
          pen(forest, a, 2),
        );
        _needles(tip, 20 - j * 1.25, a, small: k < .4);
      }
      _needles(const Offset(11, -96), 17, a, small: k < .4);
    });
  }

  void _needles(Offset p, double r, double a, {bool small = false}) {
    if (small) {
      oval(p, r, r * .29, fill(art.ink, .71 * a));
      return;
    }
    final random = math.Random(p.dx.round().abs() + 29);
    final needles = Path();
    for (var i = 0; i < 8; i++) {
      final q = p + Offset((random.nextDouble() - .5) * r * 1.7, -random.nextDouble() * r * .34);
      oval(q, r * (.26 + random.nextDouble() * .28), r * .18, fill(i.isOdd ? forest : jade, .52 * a));
      for (var j = 0; j < 9; j++) {
        final tip = q + Offset.fromDirection(-j * .37, r * (.18 + random.nextDouble() * .27));
        needles
          ..moveTo(q.dx, q.dy)
          ..lineTo(tip.dx, tip.dy);
      }
    }
    c.drawPath(needles, pen(forest, .48 * a, .84));
  }

  void reeds(Offset p, double k) {
    at(p, k, () {
      for (var i = -6; i <= 6; i++) {
        final dx = i * 8.0;
        final h = 39 + 24 * math.cos(i * 2.3);
        c.drawPath(
          Path()
            ..moveTo(0, 0)
            ..quadraticBezierTo(dx * .52, -h * 1.45, dx, -h * .73)
            ..quadraticBezierTo(dx * .65, -h * 1.24, 0, 0),
          fill(forest, .67),
        );
      }
    });
  }

  void _stone(Offset p, double r, int seed, double alpha) {
    final random = math.Random(seed + 54);
    final path = Path();
    for (var i = 0; i < 18; i++) {
      final a = math.pi * i / 9;
      final radius = r * (.82 + .21 * random.nextDouble());
      final v = p + Offset(math.cos(a) * radius, math.sin(a) * radius * .30);
      if (i == 0) {
        path.moveTo(v.dx, v.dy);
      } else {
        path.lineTo(v.dx, v.dy);
      }
    }
    path.close();
    c.drawPath(path.shift(Offset(0, r * .18)), fill(forest, alpha * .84));
    c.drawPath(
      path,
      wash(p.dy - r * .25, p.dy + r * .22, [
        Color.lerp(rock, haze, .47)!.withValues(alpha: alpha),
        rock.withValues(alpha: alpha),
      ]),
    );
    if (r > 18) {
      for (int i = 0; i < 20; i++) {
        final dx = math.sin(i * 2.4);
        oval(
          p + Offset(dx * r * .84, r * (.1 + .25 * math.sqrt(1 - dx * dx))),
          r * .07,
          .7 + i % 3,
          fill(i % 3 == 0 ? greenLeaf : lime, alpha * .73),
        );
      }
    }
    for (var i = 0; i < 26; i++) {
      final v = p + Offset((random.nextDouble() - .5) * r * 1.52, random.nextDouble() * r * .44 - r * .16);
      oval(v, r * .046, .58, fill(i % 3 == 0 ? lime : haze, alpha * .28));
    }
  }

  Offset stonePoint(double x, double u) => Offset(x - 100 + 180 * u + 11 * math.sin(u * 7), -22 - 130 * u);

  void _brook(double w, double x, double inset, double left) {
    // 左岸从远处探入，右岸只在近处收窄。碎石成簇分布，让出踏石之间的水道。
    final bank = Path()
      ..moveTo(0, -218)
      ..quadraticBezierTo(x + 85, -184, x - 13, -146)
      ..cubicTo(x - 105, -115, left + 72, -139, left + 6, -56)
      ..lineTo(0, -38);
    c.drawPath(bank, wash(-218, -55, [jade.withAlpha(0), jade.withAlpha(79), forest.withAlpha(99)]));
    c.drawPath(
      Path()
        ..moveTo(w, -151)
        ..quadraticBezierTo(w - 16, -72, x + 95, -56)
        ..quadraticBezierTo(x + 52, -49, x + 15, inset)
        ..lineTo(w, inset),
      wash(-147, 0, [jade.withAlpha(0), jade.withAlpha(65)]),
    );
    final random = math.Random(229);
    for (final (dx, dy, k) in [
      (left + 12, -85.0, 1.0),
      (left + 65, -118.0, .67),
      (x - 39, -157.0, .41),
      (w - 24, -52.0, 1.0),
      (w - 94, -17.0, .81),
    ]) {
      for (var i = 0; i < 8; i++) {
        final p = Offset(dx + (random.nextDouble() - .5) * 73 * k, dy + random.nextDouble() * 18 * k);
        at(p, k, () {
          c.scale(1, 1.57);
          _stone(Offset.zero, 12 + random.nextDouble() * 22, i, k * .82);
        });
      }
      reeds(Offset(dx, dy + 3), k * .83);
    }
    for (var i = 0; i < 6; i++) {
      final u = i / 5;
      final p = stonePoint(x, u);
      final r = 42 - 26 * u;
      ripples(p + Offset(0, r * .14), r * 1.43, .75);
      if (i > 0) at(p, 1, () => _stone(Offset.zero, r, i, 1 - u * .45), angle: .13 * math.sin(i * 2.5));
    }
    reeds(Offset(w - 26, -8), 1.36);
    _maples(w, left);
  }

  void _maples(double w, double left) {
    final end = Offset(left + math.min(153, w * .39), -171);
    final branch = Path()
      ..moveTo(-1, -232)
      ..quadraticBezierTo(43, -214, end.dx, -171);
    c.drawPath(branch, pen(forest, .74, 2.4));
    final curve = branch.computeMetrics().first;
    for (var i = 0; i < 17; i++) {
      final p = curve.getTangentForOffset(curve.length * (i + .5) / 17)!.position;
      final tip = p + Offset(16 * math.cos(i * 4), math.sin(i * 4.7) * 23 + 8);
      c.drawLine(p, tip, pen(rock, .84));
      _maple(c, tip, 10 + i % 5.0, i * .84, Color.lerp(maple, honeyLeaf, i % 3 * .31)!);
    }
  }

  Color get honeyLeaf => tone(0xffdc9849, 0xffb77644);

  void spray(Offset p, double k, double a) {
    at(p, k, () {
      c.drawPath(
        Path()
          ..moveTo(0, 0)
          ..quadraticBezierTo(-47, -8, -98, 40),
        pen(forest, a, 2),
      );
      for (var i = 0; i < 10; i++) {
        final u = i / 10;
        final point = Offset(-98 * u, 48 * u * u - 11 * u);
        final dx = i.isEven ? -42.0 : 13.0;
        final dy = 18 + 27 * math.sin(i * 2.3);
        c.drawPath(
          Path()
            ..moveTo(point.dx, point.dy)
            ..relativeQuadraticBezierTo(dx * .6, -7, dx, dy)
            ..relativeQuadraticBezierTo(-dx * .38, -dy + 9, -dx, -dy),
          fill(i.isEven ? greenLeaf : forest, a * .84),
        );
      }
    });
  }

  Color get greenLeaf => tone(0xff698565, 0xff517975);

  void _bamboo(double w) {
    for (final (x, k, tilt) in const [(8.0, .87, .12), (34.0, 1.0, -.07), (66.0, .64, .16)]) {
      at(Offset(w - x, 12), k, () {
        for (var i = 0; i < 4; i++) {
          final y = -i * 72.0;
          c.drawLine(Offset(0, y), Offset(0, y - 70), pen(greenLeaf, .75 - .12 * i, 10 - i * .85));
          c.drawLine(Offset(-3, y), Offset(-3, y - 69), pen(haze, .34 - .06 * i, 1.5));
          c.drawLine(Offset(-5, y), Offset(5, y), pen(forest, .87, 2));
        }
      }, angle: tilt);
    }
    spray(Offset(w - 49, -255), .63, .65);
    spray(Offset(w, -244), 1.14, .83);
    spray(Offset(w - 22, -198), 1.4, .91);
    spray(Offset(w, -119), .86, .8);
  }

  // 溪中第一块石头沿同一轮廓向外展开，中央凹下后成为竹泉的石钵。
  void _vessel(Offset center, double p) {
    at(center, 1, () {
      final rx = 43 + 48 * p, ry = 12 + 11 * p, depth = 8 + 57 * math.sqrt(p);
      final rim = Path();
      for (int i = 0; i < 64; i++) {
        final a = math.pi * i / 32;
        final k = 1 + (.067 - .052 * p) * (math.sin(5 * a) + .45 * math.cos(9 * a));
        final x = rx * k * math.cos(a), y = ry * k * math.sin(a);
        if (i == 0) {
          rim.moveTo(x, y);
        } else {
          rim.lineTo(x, y);
        }
      }
      rim.close();
      final wall = Path()
        ..moveTo(-rx, 0)
        ..lineTo(rx, 0)
        ..cubicTo(rx + 6 * p, depth * .42, rx - 9 * p, depth * .87, rx - 31 * p, depth)
        ..quadraticBezierTo(0, depth + ry * 1.38, -rx + 31 * p, depth)
        ..cubicTo(-rx + 12 * p, depth * .9, -rx - 7 * p, depth * .38, -rx, 0)
        ..close();
      if (p > 0) oval(Offset(0, depth + ry * .61), rx * .84, ry * .38, fill(forest, .23 * p));
      final stone = Color.lerp(rock, haze, .21 * p)!;
      c.drawPath(wall, wash(0, depth + ry, [forest, stone, rock, forest]));
      c.save();
      c.clipPath(wall);
      for (int j = 0; j < 25; j++) {
        final x = rx * math.sin(j * 2.4), y = ry + j * 1.9;
        oval(Offset(x, y), 9 + j % 6 * 4, 1.5 + j % 3, fill(j.isEven ? haze : forest, .11));
      }
      final rng = math.Random(72);
      for (int i = 0; i < 220; i++) {
        final x = (rng.nextDouble() * 2 - 1) * (rx + 12 * p);
        oval(
          Offset(x, rng.nextDouble() * (depth + ry)),
          1 + rng.nextDouble() * 2,
          .3 + rng.nextDouble(),
          fill(i % 3 == 0 ? lime : haze, .26),
        );
      }
      c.restore();
      c.drawPath(rim, wash(-ry, ry, [Color.lerp(rock, haze, .48)!, rock]));
      c.drawPath(rim, pen(haze, .64, 1.5));
      if (p > 0) {
        oval(Offset.zero, 76 * p, 15 * p, fill(jade));
        for (int j = 0; j < 36; j++) {
          final a = j * 2.4;
          oval(Offset(math.cos(a) * rx * .94, math.sin(a) * ry * .91), 3 * p, p * .98, fill(j % 2 == 0 ? lime : haze, .57));
        }
        oval(Offset.zero, 76 * p, 15 * p, pen(forest, p * .77, 2));
        ripples(Offset.zero, 38 * p, .69 * p);
      }
    });
  }

  void _spout(double x, double w) {
    at(Offset(x + 23, -169), 1, () {
      c.drawRect(
        Rect.fromLTWH(0, -12, (w - x) * 1.1, 24),
        wash(-12, 12, [forest, greenLeaf, Color.lerp(greenLeaf, haze, .39)!, forest]),
      );
      for (final dx in [54.0, 133.0]) {
        c.drawLine(Offset(dx, -12), Offset(dx, 12), pen(forest, .8, 4));
        c.drawLine(Offset(dx - 2, -12), Offset(dx - 2, 12), pen(haze, .56, 1.3));
      }
      oval(Offset.zero, 9, 12, fill(forest));
      oval(Offset.zero, 9, 12, pen(lime, .98, 2));
      oval(const Offset(-2, 2), 5, 7, fill(art.dark ? haze : jade, .73));
    }, angle: -math.atan(55 / (w - x)));
  }

  void accent(Offset p, double k) {
    switch (art.ornament) {
      case Ornament.footprints || Ornament.calendar || Ornament.history || Ornament.time:
        _maple(c, p, 11 * k, -.42, maple);
      case Ornament.library || Ornament.groups || Ornament.local:
        pine(p + Offset(0, 13 * k), .36 * k, .72);
      case Ornament.settings:
        spray(p + const Offset(9, -3), .37 * k, .88);
      default:
        c.drawCircle(p, 8 * k, fill(light, .88));
    }
  }
}

extension _JadePlaces on _Jade {
  void subpage(double w, double h) {
    final scene = art.ornament;
    final x = w * .54;
    final k = switch (scene) {
      Ornament.analysis => .9,
      Ornament.search || Ornament.calendar => .48,
      Ornament.history => .72,
      _ => .65,
    };
    final t = art.enter, wind = art.sway;
    final mist = art.approach;
    if (art.layer != _HomeLayer.objects) at(Offset(0, art.mountainOffset), k, () => _distance(w / k, x / k, 0));
    if (art.layer == _HomeLayer.room) return;
    switch (scene) {
      case Ornament.login:
        _bank(w, -31, -173);
        at(Offset(w - 69, -49 + 44 * mist), .68, _hall);
        pine(Offset(w - 26 + 55 * (1 - t), -44), .92);
        at(Offset(w * .28 - (1 - t) * (w * .28 + 50), -161 + 29 * wind), .39, () => _crane(c, art.dark, _Crane.near));
        c.drawCircle(Offset(w * .61, -140), 14, fill(light, .65));
      case Ornament.search:
        for (var i = 0; i < 2; i++) {
          final flight = _beat(art.arrival, .1 + i * .14, .79 + i * .15);
          at(
            Offset(w * (.68 - i * .21) * flight - 70 * (1 - flight), -93 - i * 41 + 24 * wind),
            .41 - i * .10,
            () => _crane(c, art.dark, i == 1 ? _Crane.near : _Crane.far),
          );
        }
        _bank(0, -9, 125);
        pine(Offset(29 - 48 * (1 - t), -13), .67);
      case Ornament.groups:
        _bank(w, -14, -w * .78);
        for (int j = -1; j <= 1; j++) {
          at(Offset(x + j * 53 * t, -22 + j.abs() * 7), 1, () {
            c.drawRect(const Rect.fromLTWH(-64, -132, 128, 139), fill(forest));
            c.drawRect(const Rect.fromLTWH(-61, -129, 122, 134), fill(haze));
            c.save();
            c.clipRect(const Rect.fromLTWH(-64, -136, 128, 136));
            c.drawRect(const Rect.fromLTWH(-64, -136, 128, 136), wash(-136, 0, [greenLeaf, haze, jade]));
            at(const Offset(-86, 14), .48, () => _distance(380, 190, 0));
            c.drawCircle(const Offset(23, -68), 7, fill(light));
            for (int i = 0; i < 6; i++) {
              c.drawLine(Offset(50, -118 + i * 21), Offset(66, -118 + i * 21), pen(haze, .9, 2));
            }
            c.drawLine(const Offset(50, -118), const Offset(50, -13), pen(haze, .9));
            c.restore();
          }, angle: (j * .29 + .13) * t);
        }
      case Ornament.local:
        _bank(0, -12, 180);
        at(Offset(38 - 64 * mist, -26), .74, () => _riverside(c, light, art.dark));
        reeds(Offset(w - 15, 3), 1.35);
        spray(Offset(w + 87 * (1 - t), -178), 1.04, .78);
        at(const Offset(0, 0), 1, () {
          c.skew(wind * .1, 0);
          spray(const Offset(125, -185), .74, .75);
          c.drawCircle(const Offset(54, -70), 4, fill(light, .9));
        });
      case Ornament.history:
        _maples(w, 0);
        for (var i = 0; i < 5; i++) {
          final p = Offset(x - 91 + 42 * i, -14 - 18 * i.toDouble());
          final rise = _beat(art.arrival, .05 + i * .095, .61 + i * .09);
          ripples(p, (46 - i * 5) * rise, .62);
          _stone(p.translate(0, 24 * (1 - rise)), 31 - i * 4, i, (.86 - i * .09) * rise);
        }
        _maple(c, Offset(x + 50 + 47 * wind, -15 - 140 * (1 - t)), 10, .48 + wind * 4, maple);
      case Ornament.calendar:
        final moon = Offset(w * .62, -70 - 62 * t);
        art._glow(c, moon, 93, light.withAlpha(93));
        c.drawCircle(moon, 24, fill(haze, .92));
        _waterLight(c, Rect.fromLTWH(0, -46, w, 46), w * .62, light);
        spray(Offset(w + 6 + 68 * (1 - t), -144), 1.07, .77);
        reeds(Offset(16, 4 + 54 * mist), 1.14);
      case Ornament.analysis:
        c.drawCircle(Offset(w * .33, -88 - 80 * t), 20, fill(light, .66));
        _bank(w, -14, -146);
        for (var i = 0; i < 4; i++) {
          pine(Offset(w - 20 - i * 29 + (1 - t) * (70 + i * 19), -34 + i * 5), .89 - i * .14);
        }
      case Ornament.detail || Ornament.series:
        art._lakeDetail(c, w, h, light, scene == Ornament.series);
      default:
        break;
    }
  }
}
