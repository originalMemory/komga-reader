part of 'landscape.dart';

double _backdropScale(Size size) => math.min(1.65, math.min(size.width / 390, size.height / 460));

extension _Places on _Scenery {
  double get mountainOffset => 42 * approach;

  void _vignette(Canvas canvas, Size size) {
    final scale = math.min(size.height / 128, size.width / 235);
    canvas.translate(size.width, size.height);
    canvas.scale(scale);
    final login = ornament == Ornament.login;
    if (style == BookTheme.petal && ornament == Ornament.footprints) {
      final flowers = _Petal(this, canvas);
      canvas.translate(3, -113);
      flowers.sprigOfGold(.87);
      for (var i = 0; i < 6; i++) {
        flowers.osmanthus(Offset(-26 - i * 21, 91 + 9 * math.sin(i * 2)), 5, .74);
      }
      return;
    }
    _glow(canvas, const Offset(-62, -33), 112, accent.withValues(alpha: .24));
    if (stars) {
      for (final radius in [94.0, 101.0, 128.0]) {
        canvas.drawCircle(const Offset(-24, 26), radius, _pen(ink, .24));
      }
      _constellation(canvas, const Offset(-176, -15), .71);
      _moon(canvas, const Offset(-46, -69), 21, .96);
      if (login) _trail(canvas, const Offset(-100, -82), 64, .85);
    } else {
      final garden = _Petal(this, canvas);
      garden.at(const Offset(6, -112), () => garden.vine(.83), scale: .74);
      garden.at(const Offset(0, 9), () => garden.jadeBranch(.91), scale: .6);
    }
  }

  // 横向景物跟随页面宽度，树木与建筑等主体等比绘制。悬浮栏下继续铺底色。
  void _backdrop(Canvas canvas, Size size) {
    final scale = _backdropScale(size);
    canvas.scale(scale);
    final w = size.width / scale, h = (size.height - bottomInset) / scale;
    canvas.translate(0, h);
    switch (style) {
      case BookTheme.jade:
        _Jade(this, canvas).subpage(w, h);
      case BookTheme.orrery:
        _Orrery(this, canvas).subpage(w);
      case BookTheme.petal:
        _Petal(this, canvas).subpage(w, h);
      default:
        break;
    }
  }

  void _lakeDetail(Canvas canvas, double w, double h, Color sun, bool series) {
    final river = _Jade(this, canvas);
    final x = w * (series ? .72 : .36);
    final tint = series ? river.jade : river.lime;
    canvas.drawRect(
      Rect.fromLTRB(0, -h, w, 0),
      river.wash(-h, 0, [tint.withAlpha(49), tint.withAlpha(0), tint.withAlpha(17)]),
    );
    // 借岸边树枝框景，日光与倒影共用一条轴。
    if (series) {
      river.at(Offset(w + 74 * approach, -h - 69 - 28 * approach), .73, () {
        canvas.scale(-1, -1);
        river._pineBough(390, 0);
      });
    } else {
      river.at(Offset(w, -h - 83 * approach), 1.18, () {
        canvas.scale(-1, 1);
        _willow(canvas);
      });
    }
    final sky = Offset(x, -168 + 63 * approach);
    _glow(canvas, sky, 110, sun.withAlpha(59));
    canvas.drawCircle(sky, 12, river.fill(sun, .53));
    _waterLight(canvas, Rect.fromLTWH(0, -42, w, 42), x, sun);
    river.ripples(Offset(x, -16), 37 * enter, .33);
    river.reeds(Offset(w - 6, 2 + 52 * (1 - enter)), .69);
    if (series) {
      for (int i = 0; i < 4; i++) {
        final u = _beat(arrival, .11 + i * .08, .72 + i * .08);
        river.at(
          Offset((w * .57 - 32 * i) * u - 45 * (1 - u), -156 + i * 9 + 14 * sway),
          .36,
          () => _Pond(canvas, Size(w, h), dark, unit: 1).goose(i + u * 9),
        );
      }
      // 远桥横跨左岸，桥洞随跨度等距分布。
      canvas.translate(-104 * (1 - enter), 0);
      final width = math.min(w * .56, 350.0);
      final arch = width / 5;
      final bridge = Path()..moveTo(0, -38);
      for (int i = 0; i < 5; i++) {
        final x = arch * i;
        bridge
          ..lineTo(x + 3, -38)
          ..cubicTo(x + 4, -59, x + arch - 4, -59, x + arch - 3, -38)
          ..lineTo(x + arch, -38);
      }
      bridge
        ..lineTo(width, -57)
        ..lineTo(0, -57)
        ..close();
      final stone = Paint()..color = ink.withValues(alpha: .57);
      canvas.drawPath(bridge, stone);
      canvas.save();
      canvas.translate(0, -57);
      canvas.scale(1, -.5);
      canvas.drawPath(bridge, Paint()..color = ink.withValues(alpha: .16));
      canvas.restore();
      for (final y in [-63.0, -57.0]) {
        canvas.drawLine(Offset(0, y), Offset(width, y), _pen(ink, .62, 1.6));
      }
      for (int i = 0; i <= 15; i++) {
        final x = width * i / 15;
        canvas.drawLine(Offset(x, -57), Offset(x, -65), _pen(ink, .6, 1.8));
      }
      final bank = Path()
        ..moveTo(width - 27, -35)
        ..cubicTo(width + 1, -45, width - 12, -70, width + 13, -57)
        ..quadraticBezierTo(width + 42, -39, width + 68, -36)
        ..quadraticBezierTo(width + 15, -31, width - 27, -35);
      canvas.drawPath(bank, stone);
      for (final (x, height) in const [(7, 24), (16, 35), (25, 18)]) {
        _fir(canvas, width + x, -50, height.toDouble(), ink.withValues(alpha: .66));
      }
      return;
    }
    river.at(Offset(w - 49 + 76 * approach, -34), .61, () => _riverside(canvas, sun, dark));
    canvas.translate(w * .22 - 45 * (1 - enter), -20 + 31 * (1 - enter));
    final brush = Paint();
    for (final r in [41.0, 59.0]) {
      canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: r * 2, height: r * .32), _pen(ink, .33));
    }
    for (final (x, y, r) in const [(-32, -6, 16), (22, -4, 19), (-8, 4, 14), (42, 5, 9)]) {
      canvas.drawArc(
        Rect.fromCenter(center: Offset(x.toDouble(), y.toDouble()), width: r * 2.0, height: r * .68),
        .84,
        5.72,
        true,
        brush..color = ink.withValues(alpha: .69),
      );
    }
    canvas.drawLine(const Offset(0, 1), const Offset(2, -21), _pen(ink, .77, 1.5));
    canvas.translate(2, -19);
    canvas.scale(.6 + .4 * enter, 1);
    final petal = Path()
      ..quadraticBezierTo(-9, -6, 0, -18)
      ..quadraticBezierTo(9, -6, 0, 0);
    for (final a in [-1.16, 1.16, -.61, .61, 0.0]) {
      canvas.save();
      canvas.rotate(a * (.18 + .82 * enter));
      canvas.drawPath(petal, brush..color = Color(dark ? 0xffefc2b2 : 0xfffff6e5));
      canvas.drawPath(petal, _pen(const Color(0xffcd887d), .92, .9));
      canvas.restore();
    }
  }

  void _willow(Canvas canvas) {
    final branch = Path()
      ..moveTo(-4, 5)
      ..quadraticBezierTo(37, 42, 111, 21);
    canvas.drawPath(branch, _pen(ink, .32, 2));
    final curve = branch.computeMetrics().first;
    for (int i = 0; i < 11; i++) {
      final p = curve.getTangentForOffset(curve.length * (i + .6) / 11)!.position;
      final x = p.dx, y = p.dy;
      final length = 38 + 19 * math.sin(i * 1.7);
      canvas.drawPath(
        Path()
          ..moveTo(x, y)
          ..quadraticBezierTo(x + 8, y + 12, x - 9, y + length),
        _pen(ink, .23),
      );
      for (int j = 0; j < 5; j++) {
        final t = j / 5;
        final dx = x + 16 * t - 25 * t * t, dy = y + 24 * t + (length - 24) * t * t;
        canvas.drawPath(
          Path()
            ..moveTo(dx, dy)
            ..relativeQuadraticBezierTo(j.isEven ? -9 : 6, 6, -4, 13)
            ..quadraticBezierTo(dx, dy + 6, dx, dy),
          Paint()..color = ink.withValues(alpha: .27),
        );
      }
    }
  }

  // 星仪使用同一片静态星野，亮星和星云偏向画面下方。
  void _stardust(Canvas canvas, double w, double depth) {
    _glow(canvas, Offset(w * .72, -depth * .33), depth * 1.2, ink.withValues(alpha: .19));
    _glow(canvas, Offset(w * .3, -depth * .6), depth * .67, const Color(0xff9878e6).withValues(alpha: .17));
    for (int i = 0; i < w * .29; i++) {
      final x = w * (i * .618034 % 1);
      final p = Offset(x, -depth * (.05 + ((i * 37) % 101) / 102));
      final tint = (i.isEven ? light : ink).withValues(alpha: .21 + .12 * (i % 5));
      if (i % 17 == 0) {
        _star(canvas, p, 3 + i % 3.0, tint);
      } else {
        canvas.drawCircle(p, .48 + (i % 4) * .27, Paint()..color = tint);
      }
    }
  }

  void _planet(Canvas canvas, Offset center, double r) {
    final disk = Rect.fromCircle(center: center, radius: r);
    _glow(canvas, center, r * 1.38, light.withValues(alpha: .21));
    final colors = dark
        ? const [Color(0xffffdfae), Color(0xffae86cc), Color(0xff534b96), Color(0xff211f46)]
        : const [Color(0xfffff0cd), Color(0xffedba8c), Color(0xff9981c7), Color(0xff594b8f)];
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.61, -.75),
          radius: .86,
          colors: colors,
          stops: const [0, .24, .62, 1],
        ).createShader(disk),
    );
    canvas.drawArc(disk, 3.1, 2.1, false, _pen(light, .85, 1.2));
  }

  void _starGate(Canvas canvas, Size size) {
    final scale = math.min(1.58, math.min(size.width / 390, (size.height - bottomInset) / 390));
    if (scale <= 0) return;
    canvas.translate(0, size.height - bottomInset);
    canvas.scale(scale);
    final w = size.width / scale;
    _stardust(canvas, w, 258);
    canvas.translate(w * .5, -95 + 96 * approach);
    for (int j = 0; j < 5; j++) {
      canvas.drawRect(
        Rect.fromLTWH(-103 - j * 6, 65 + j * 6, 206.0 + 12 * j, 5),
        Paint()..color = ink.withAlpha(158 - j * 15),
      );
    }
    canvas.drawCircle(Offset.zero, 89, Paint()..color = const Color(0xff302d53));
    _constellation(canvas, const Offset(-56, 23), .8);
    canvas.rotate((1 - enter) * .83);
    _glow(canvas, Offset.zero, 161, light.withValues(alpha: .1 + .34 * enter));
    for (final r in [73.0, 95.0, 102.0, 129.0, 133.0]) {
      canvas.drawCircle(Offset.zero, r, _pen(r == 95 ? ink : light, .66, r == 129 ? 3 : 1));
    }
    for (int i = 0; i < 96; i++) {
      final a = math.pi * i / 48;
      canvas.drawLine(Offset.fromDirection(a, 106), Offset.fromDirection(a, i % 4 == 0 ? 126 : 113), _pen(ink, .64));
      if (i % 12 == 0) _star(canvas, Offset.fromDirection(a, 95), 10, light);
    }
    _star(canvas, Offset.zero, 43, light);
    _star(canvas, Offset.zero, 19, ink);
  }

  void _starBook(Canvas canvas) {
    final brass = _pen(light, .91, 1.4);
    final cover = Paint()..color = Color(dark ? 0xff403868 : 0xff65558d);
    final script = _pen(const Color(0xff67446a), .53, .92);
    final paper = Paint()
      ..shader = LinearGradient(
        colors: dark
            ? const [Color(0xff6c5664), Color(0xffbf9f85), Color(0xffd3bca1), Color(0xff856778)]
            : const [Color(0xffbe9a85), Color(0xfff1dfc8), Color(0xfffff7e8), Color(0xffe1c7ae)],
        stops: const [0, .12, .68, 1],
      ).createShader(const Rect.fromLTWH(0, -34, 88, 75));
    for (final side in [-1.0, 1.0]) {
      canvas.save();
      canvas.scale(side, 1);
      final board = Path()
        ..moveTo(0, 41)
        ..quadraticBezierTo(23, 26, 91, 31)
        ..lineTo(72, -20)
        ..quadraticBezierTo(22, -27, 0, -10)
        ..close();
      canvas.drawPath(board, cover);
      canvas.drawPath(board, brass);
      final page = Path()
        ..moveTo(0, -12)
        ..cubicTo(20, -35, 44, -19, 67, -30)
        ..lineTo(82, 19)
        ..cubicTo(58, 30, 27, 11, 0, 33)
        ..close();
      for (final dy in [6.0, 3.0, 0.0]) {
        final sheet = page.shift(Offset(dy * .7, dy));
        canvas.drawPath(sheet, paper);
        canvas.drawPath(sheet, _pen(const Color(0xffaa7240), .92));
      }
      for (int i = 0; i < 6; i++) {
        final y = i * 5.3;
        canvas.drawPath(
          Path()
            ..moveTo(12, y - 10)
            ..quadraticBezierTo(24, y - 17, 45 + y * .26, y - 15),
          script,
        );
      }
      _star(canvas, const Offset(60, -3), 8, const Color(0xffad7136));
      canvas.restore();
    }
    canvas.drawPath(
      Path()
        ..moveTo(25, 23)
        ..lineTo(35, 22)
        ..lineTo(40, 49)
        ..lineTo(34, 45)
        ..lineTo(30, 52)
        ..close(),
      cover,
    );
    canvas.drawLine(const Offset(0, -12), const Offset(0, 39), brass);
  }
}

void _riverside(Canvas canvas, Color sun, bool dark) {
  final forest = Color(dark ? 0xff203f4d : 0xff36736e);
  final brush = Paint();
  // 岸线向左探入水面，树影遮住屋基。
  canvas.drawPath(
    Path()
      ..moveTo(-177, 1)
      ..cubicTo(-92, -4, -70, -43, 8, -37)
      ..quadraticBezierTo(72, -32, 123, -64)
      ..lineTo(123, 1)
      ..quadraticBezierTo(15, 12, -177, 1),
    brush..color = forest.withValues(alpha: .64),
  );
  canvas.save();
  canvas.translate(29, -27);
  canvas.scale(.68);
  canvas.drawRect(const Rect.fromLTRB(-38.76, -34, 38.76, 3), brush..color = forest);
  for (int i = -3; i <= 3; i++) {
    canvas.drawRect(Rect.fromLTWH(i * 9.12 - 2, -23, 4, 14), brush..color = sun.withValues(alpha: i.isOdd ? .84 : .54));
  }
  final roof = Path()
    ..moveTo(-57, -38)
    ..quadraticBezierTo(-38, -28, 0, -57)
    ..quadraticBezierTo(38, -28, 57, -38)
    ..quadraticBezierTo(46, -21, 0, -29)
    ..quadraticBezierTo(-46, -21, -57, -38);
  canvas.drawPath(roof, brush..color = Color.lerp(forest, const Color(0xff102e39), .36)!);
  canvas.restore();
  for (final (x, y, h) in const [
    (-106, -9, 22),
    (-91, -13, 32),
    (-75, -15, 46),
    (-62, -16, 29),
    (-33, -15, 47),
    (-23, -16, 29),
    (30, -22, 41),
    (49, -15, 83),
    (67, -19, 62),
    (84, -9, 94),
    (98, -16, 68),
  ]) {
    _fir(canvas, x.toDouble(), y.toDouble(), h.toDouble(), forest.withValues(alpha: .9));
  }
  canvas.drawPath(
    Path()
      ..moveTo(-99, 0)
      ..quadraticBezierTo(-5, -42, 105, -12)
      ..lineTo(105, 0)
      ..close(),
    brush..color = forest.withValues(alpha: .83),
  );
}
