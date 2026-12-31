part of 'landscape.dart';

/// 潮汐的页面用整幅海景，较小的空间只取鲸尾、鱼群与珊瑚的局部。
extension _Tide on _Scenery {
  Color _sea(int day, int night) => Color(dark ? night : day);
  Color get _foam => _sea(0xfffffcf2, 0xffa6e8ff);
  Color get _coral => _sea(0xffe47950, 0xffffba82);
  Color get _blue => _sea(0xff368ab4, 0xff65b4e0);

  void _tide(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    switch (scene) {
      case _Scene.page:
        _tidePage(canvas, size);
      case _Scene.banner:
        final k = math.min(w / 180, h / 120);
        if (ornament == Ornament.home) {
          _waves(canvas, w, h * .71, h * .37, _blue, .52);
          canvas.translate(w * .64, h - 23);
          canvas.scale(math.min(w / 140, 1.15));
          _fluke(canvas, .96);
        } else {
          _waves(canvas, w, h * .68, h * .58, _blue, .43);
          canvas.translate(w - 63 * k, h - 46 * k);
          canvas.scale(k);
          if (ornament == Ornament.login) {
            canvas.drawPath(
              Path()
                ..moveTo(-68, 8)
                ..quadraticBezierTo(-23, -12, 16, 0)
                ..lineTo(55, 11)
                ..quadraticBezierTo(-10, 15, -68, 8),
              Paint()..color = ink.withValues(alpha: .62),
            );
            _beacon(canvas, Offset.zero, .58);
          } else {
            _shell(canvas, Offset.zero, 1.15, .93);
            _shell(canvas, const Offset(32, 20), .54, .78);
          }
        }
      case _Scene.cover:
        final rect = cover!;
        canvas.translate(rect.right, rect.bottom);
        canvas.scale(math.min(1.0, rect.width / 140));
        for (final r in [21.0, 33.0]) {
          canvas.drawOval(Rect.fromCenter(center: const Offset(-5, 0), width: r * 2.5, height: r * .43), _pen(ink, .45));
        }
        _reef(canvas, const Offset(6, 4), .63, .76);
        _bubbles(canvas, const Offset(11, -30), .92);
      case _Scene.panel:
      case _Scene.sidebar:
        final scale = math.min(w / 245, h / 360).clamp(.5, 1.55);
        canvas.translate(0, h);
        canvas.scale(scale);
        _reef(canvas, const Offset(12, 4), 1.85, .41);
        _shoal(canvas, const Offset(91, -61), 1.2, .47);
        _bubbles(canvas, const Offset(24, -104), .45);
      case _Scene.caption:
        _waves(canvas, w, h * .79, h * .37, ink, .17);
        canvas.translate(w - 38, h * .56);
        canvas.scale(math.min(w / 100, h / 35));
        _shoal(canvas, Offset.zero, .84, .84);
      case _Scene.button:
      case _Scene.tab:
      case _Scene.navigation:
        final button = scene == _Scene.button;
        final color = button ? (dark ? const Color(0xff164568) : Colors.white) : ink;
        if (scene == _Scene.tab) canvas.clipRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(h / 2)));
        _waves(canvas, w, h * .88, h * .24, color, .19);
        _fish(canvas, Offset(w - 14, h - 12), .42, color, .72);
        if (!button) _fish(canvas, Offset(14, h - 15), .51, color, .53);
        if (scene == _Scene.navigation) _bubbles(canvas, Offset(w - 13, h - 13), .55);
      case _Scene.mark when ornament == Ornament.empty:
        canvas.translate(w / 2, h / 2);
        canvas.scale(math.min(w / 192, h / 92));
        _glow(canvas, Offset.zero, 56, _blue.withValues(alpha: .4));
        _TideView(this, canvas, 192, 0)._jelly(const Offset(0, -12), 1.05, 0);
        _shoal(canvas, const Offset(-55, -12), .85, .68);
        _bubbles(canvas, const Offset(38, 4), .86);
      case _Scene.card:
      case _Scene.settings:
      case _Scene.mark:
        _tideEdge(canvas, size);
    }
  }

  void _tideEdge(Canvas canvas, Size size) {
    final mark = scene == _Scene.mark;
    final settings = scene == _Scene.settings;
    final scale = mark
        ? math.min(size.width / 102, size.height / 34)
        : math.min(size.width / 234, size.height / 78).clamp(.35, settings ? 1.7 : 1.1);
    final alpha = mark
        ? 0.96
        : settings
        ? 0.46
        : .63;
    canvas.translate(size.width, size.height);
    canvas.scale(scale);
    if (!mark) _reef(canvas, const Offset(-4, 7), .71, alpha * .62);
    switch (ornament) {
      case Ornament.home || Ornament.bookmark || Ornament.week || Ornament.analysis || Ornament.account:
        canvas.translate(mark ? -42 : -62, mark ? -5 : -2);
        canvas.scale(mark ? 0.84 : 1.07);
        _fluke(canvas, alpha);
      case Ornament.library || Ornament.calendar || Ornament.warning || Ornament.layout:
        _shell(canvas, mark ? const Offset(-30, -8) : const Offset(-59, 2), mark ? 0.66 : .86, alpha);
        _bubbles(canvas, mark ? const Offset(-62, -3) : const Offset(-91, -6), alpha);
      case Ornament.detail || Ornament.appearance || Ornament.backup || Ornament.failure || Ornament.settings:
        _reef(canvas, mark ? const Offset(-26, 3) : const Offset(-55, 8), mark ? 0.58 : .87, alpha);
        _bubbles(canvas, Offset(mark ? -58 : -91, -4), alpha);
      default:
        _shoal(canvas, mark ? const Offset(-45, -17) : const Offset(-72, -15), mark ? 0.86 : 1, alpha);
    }
  }

  void _bubbles(Canvas canvas, Offset p, double a) {
    for (final (offset, r) in const [(Offset.zero, 4.1), (Offset(8, -9), 2.6), (Offset(3, -16), 1.6)]) {
      canvas.drawCircle(p + offset, r, _pen(_blue, a, .9));
      canvas.drawCircle(p + offset - Offset(r * .38, r * .35), r * .23, Paint()..color = ink.withValues(alpha: a));
    }
  }

  static final _fishOutline = Path()
    ..moveTo(-9, 0)
    ..lineTo(-18, -6)
    ..quadraticBezierTo(-15, 0, -18, 6)
    ..lineTo(-9, 1)
    ..quadraticBezierTo(2, 9, 15, 0)
    ..quadraticBezierTo(10, -4, 3, -4)
    ..lineTo(-4, -8)
    ..lineTo(-3, -4)
    ..close();

  void _fish(Canvas canvas, Offset p, double k, Color color, double a) {
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.scale(k);
    canvas.rotate(-.25);
    canvas.drawPath(_fishOutline, Paint()..color = color.withValues(alpha: a));
    canvas.drawLine(const Offset(-5, -1), const Offset(8, -2), _pen(Colors.white, a * .56, .8));
    canvas.restore();
  }

  void _shoal(Canvas canvas, Offset p, double k, double a) {
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.scale(k);
    _fish(canvas, const Offset(-28, 8), .5, _blue, a);
    _fish(canvas, const Offset(-14, -6), .37, _coral, a);
    _fish(canvas, Offset.zero, .75, ink, a);
    _fish(canvas, const Offset(21, 6), .36, _blue, a);
    _bubbles(canvas, const Offset(27, 3), a * .85);
    canvas.restore();
  }

  void _fluke(Canvas canvas, double alpha) {
    for (final sign in [-1.0, 1.0]) {
      canvas.save();
      canvas.scale(sign, 1);
      canvas.drawPath(
        Path()
          ..moveTo(0, 0)
          ..lineTo(0, -19)
          ..cubicTo(10, -36, 27, -24, 43, -29)
          ..quadraticBezierTo(34, -14, 18, -14)
          ..quadraticBezierTo(6, -13, 5, 0)
          ..close(),
        Paint()..color = ink.withValues(alpha: alpha),
      );
      canvas.drawPath(
        Path()
          ..moveTo(2, -6)
          ..quadraticBezierTo(7, -23, 30, -25)
          ..moveTo(4, -17)
          ..quadraticBezierTo(11, -26, 20, -26),
        _pen(_foam, alpha * .7),
      );
      canvas.drawPath(
        Path()
          ..moveTo(8, -3)
          ..quadraticBezierTo(15, -4, 19, -11)
          ..moveTo(5, 0)
          ..lineTo(31, 0)
          ..moveTo(18, 4)
          ..lineTo(44, 4),
        _pen(_blue, alpha * .72, 1.2),
      );
      canvas.drawCircle(const Offset(24, -9), 2, Paint()..color = _coral.withValues(alpha: alpha));
      canvas.drawCircle(const Offset(35, -12), 1.4, Paint()..color = _blue.withValues(alpha: alpha));
      canvas.restore();
    }
  }

  void _shell(Canvas canvas, Offset p, double k, double a) {
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.scale(k);
    canvas.rotate(.36);
    final shell = Path()
      ..moveTo(-4, 0)
      ..quadraticBezierTo(-34, -14, -23, -23)
      ..quadraticBezierTo(-22, -31, -15, -30)
      ..quadraticBezierTo(-11, -37, -5, -34)
      ..quadraticBezierTo(1, -39, 7, -34)
      ..quadraticBezierTo(15, -37, 18, -27)
      ..quadraticBezierTo(28, -25, 25, -18)
      ..quadraticBezierTo(23, -8, 4, 0)
      ..lineTo(7, 4)
      ..lineTo(-7, 4)
      ..close();
    canvas.drawPath(shell, Paint()..color = _coral.withValues(alpha: a));
    for (int i = -4; i <= 4; i++) {
      canvas.drawLine(Offset.zero, Offset(i * 5.5, -33 + i * i * .79), _pen(const Color(0xfffffae5), a * .9, 1.1));
    }
    canvas.restore();
  }

  void _reef(Canvas canvas, Offset p, double k, double alpha) {
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.scale(k);
    for (final sign in [-1.0, 1.0]) {
      canvas.save();
      canvas.scale(sign, 1);
      final path = Path()
        ..moveTo(0, 0)
        ..cubicTo(-2, -18, 14, -22, 17, -39)
        ..moveTo(8, -20)
        ..quadraticBezierTo(8, -31, 3, -37)
        ..moveTo(5, -12)
        ..cubicTo(13, -22, 27, -13, 31, -26)
        ..moveTo(14, -30)
        ..quadraticBezierTo(25, -30, 26, -45)
        ..moveTo(4, -34)
        ..lineTo(5, -46)
        ..moveTo(21, -19)
        ..quadraticBezierTo(28, -14, 38, -21)
        ..moveTo(22, -33)
        ..quadraticBezierTo(27, -31, 33, -39)
        ..moveTo(1, -7)
        ..quadraticBezierTo(14, -3, 22, -11);
      canvas.drawPath(path, _pen(sign < 0 ? _coral : _blue, alpha, 1.75));
      canvas.restore();
    }
    canvas.restore();
  }

  void _waves(Canvas canvas, double w, double y, double depth, Color color, double a) {
    for (int i = 0; i < 4; i++) {
      final level = y + i * depth * .135;
      final path = Path()
        ..moveTo(0, level)
        ..cubicTo(w * .28, level - depth * .65, w * .55, level + depth * .66, w, level - depth * .34)
        ..lineTo(w, level + depth * 3)
        ..lineTo(0, level + depth * 3)
        ..close();
      canvas.drawPath(path, Paint()..color = color.withValues(alpha: a * .52));
      canvas.drawPath(path, _pen(_foam, a, .8));
    }
  }

  // 岸线、折光铺满窗口，主体等比缩放。悬浮栏下仍保留海水和浅滩。
  void _tidePage(Canvas canvas, Size size) {
    final k = _TideView.scale(size, bottomInset);
    if (k <= 0) return;
    canvas.translate(0, size.height - bottomInset);
    canvas.scale(k);
    final w = size.width / k, inset = bottomInset / k;
    final sea = _TideView(this, canvas, w, inset);
    final depth = math.max(350.0, (size.height - bottomInset) / k * .82);
    final swell = 1 - enter;
    switch (ornament) {
      case Ornament.home || Ornament.library || Ornament.footprints || Ornament.settings:
        if (layer != _HomeLayer.objects) {
          canvas.save();
          switch (ornament) {
            case Ornament.home:
              _cape(canvas, w, inset, depth);
            case Ornament.library || Ornament.settings:
              _deepWater(canvas, w, inset, depth);
              sea.depth();
            default:
              sea.shore(depth);
          }
          canvas.restore();
          // 让海面与原本的纸色相接，鲸、水母和窗框保留独立的近景对比度。
          final mist = _sea(0xfff2faf9, 0xff101f34);
          canvas.drawRect(
            Rect.fromLTRB(0, -340, w, inset),
            sea.wash(-340, 24, [mist.withAlpha(0), mist.withAlpha(88), mist.withAlpha(53), mist.withAlpha(92)]),
          );
        }
        if (layer == null) sea.still(ornament);
        if (layer != _HomeLayer.room) sea.foreground(ornament);
      case Ornament.login:
        canvas.translate(0, 108 * approach);
        final p = Offset(w * .5, -132);
        final rim = Rect.fromCircle(center: p, radius: 151);
        canvas.drawCircle(p, 153, sea.wash(-280, 0, [_blue.withAlpha(88), sea.foam.withAlpha(160), sea.navy.withAlpha(140)]));
        canvas.save();
        canvas.clipPath(Path()..addOval(rim));
        _glow(canvas, p, 188, _blue.withValues(alpha: .19));
        _beacon(canvas, Offset(w * .66, -125), .52);
        _waves(canvas, w, -129, 86, _blue, .28);
        _reef(canvas, Offset(23, 12), 1.93, .53);
        _shoal(canvas, Offset(w * .5 - 143 * (1 - enter), -93 + 18 * sway), 1.24, .77);
        canvas.restore();
        canvas.drawCircle(p, 151, _pen(sea.brass, .89, 13));
        for (final r in [147.0, 155.0]) {
          canvas.drawCircle(p, r, _pen(ink, .7, 2.1));
        }
        for (int i = 0; i < 16; i++) {
          final a = math.pi * i / 8 + .47 * (1 - enter);
          canvas.drawCircle(p + Offset(math.cos(a), math.sin(a)) * 151, 3.6, Paint()..color = ink.withValues(alpha: .47));
        }

      case Ornament.series:
        _glow(canvas, Offset(w * .72, -121), 123, _coral.withValues(alpha: .36));
        canvas.drawCircle(Offset(w * .72, -121), 23, Paint()..color = _coral.withValues(alpha: .56));
        _arch(canvas, -83 * approach, -42, 1.24);
        _arch(canvas, w + 54 * approach, -30, -.72);
        _waves(canvas, w, -54 + 26 * sway, 68, _blue, .57);
        for (int j = 0; j < 3; j++) {
          final pos = Offset(w * (.4 + j * .13) * enter - 34 * (1 - enter), -186 + j * 14 + 24 * sway);
          canvas.drawPath(_gull.shift(pos), _pen(ink, .75, 1.6));
        }
      case Ornament.detail:
        _glow(canvas, Offset(w - 15, -74), 175, _blue.withValues(alpha: .32));
        _waves(canvas, w, -108 + 80 * approach, 115, _blue, .32);
        final rng = math.Random(56);
        for (int j = 0; j < 60; j++) {
          final x = w * rng.nextDouble(), y = -94 * rng.nextDouble() + 80 * approach;
          canvas.drawArc(Rect.fromLTWH(x, y, 72, 21), .28, 2.38, false, _pen(sea.foam, .38, 1.2));
        }
        _reef(canvas, Offset(w - 27, -9), 2.77 - 1.8 * swell, .78);
        _reef(canvas, Offset(w - 108, 2), 1.38 - approach, .67);
        _shell(canvas, Offset(w * .71, -36 + 51 * swell), .96, .71);
        _shoal(canvas, Offset(w * .34 - (1 - enter) * 191, -63 + 24 * sway), 1.31, .66);
      case Ornament.search:
        final beacon = Offset(w * .73, -56 + 66 * approach);
        _glow(canvas, beacon + const Offset(0, -70), 118, _coral.withAlpha(62));
        final apex = beacon - const Offset(0, 70);
        sea.at(apex, 1, () {
          final beam = Path()
            ..lineTo(-w, -42)
            ..lineTo(-w, 38)
            ..close();
          canvas.drawPath(
            beam,
            Paint()
              ..shader = LinearGradient(colors: [_coral.withAlpha(0), sea.foam]).createShader(Rect.fromLTRB(-w, -42, 0, 42)),
          );
        }, angle: .69 * (1 - enter) + .09);
        _beacon(canvas, beacon, .76);
        _waves(canvas, w, -61 + 41 * approach, 80, _blue, .38);
        _shoal(canvas, Offset(w * .28 - 111 * swell, -27), .92, .54);
      case Ornament.calendar:
        _waves(canvas, w, -49 + 52 * approach, 76, _blue, .27);
        for (var i = 0; i < 7; i++) {
          final phase = _beat(arrival, i * .07, .52 + i * .07);
          final p = Offset(w * .5 + (i - 3) * math.min(w * .12, 53), -26 - (43 + 45 * math.sin(i * math.pi / 6)) * phase);
          final disk = Path()..addOval(Rect.fromCircle(center: p, radius: 11 * phase));
          final dx = (i < 3 ? -1 : 1) * (4.0 + 6 * math.min(i, 6 - i));
          canvas.drawPath(disk, sea.fill(_blue.withAlpha(56)));
          canvas.drawPath(
            Path.combine(PathOperation.difference, disk, disk.shift(Offset(dx, 0))),
            sea.fill(_coral.withAlpha(159)),
          );
        }
      case Ornament.history:
        _waves(canvas, w, -55 + 47 * approach, 38, _blue, .21);
        _reef(canvas, Offset(w * .73, -7), 1.86 - 1.1 * approach, .73);
        sea.at(Offset(w * .39, -36), 1, () {
          for (int j = 0; j < 2; j++) {
            final top = j == 1;
            sea.at(Offset.zero, 1, () {
              if (top) {
                canvas.translate(-91, 0);
                canvas.rotate(-.74 * enter);
                canvas.scale(1, -1);
                canvas.translate(91, 0);
              }
              final fan = Path()
                ..moveTo(-96, 0)
                ..cubicTo(-61, 38, 57, 56, 96, 0)
                ..quadraticBezierTo(0, -21, -96, 0);
              canvas.drawPath(fan, sea.wash(-9, 42, [sea.foam, _coral, sea.brass]));
              for (int i = -7; i <= 7; i++) {
                canvas.drawLine(Offset(i * 12, 1), Offset(i * 7, 40 - i * i * .5), _pen(sea.foam, .51, 1));
              }
            });
          }
          final pearl = Offset(21, -2 - 30 * enter);
          _glow(canvas, pearl, 65, _coral.withValues(alpha: enter * .72));
          canvas.drawCircle(pearl, 21 * enter, sea.wash(-62, -23, [sea.foam, _coral, sea.foam]));
        });
      case Ornament.analysis:
        final center = Offset(w * .61, -97);
        _glow(canvas, center, 149, _blue.withAlpha(111));
        for (int j = 0; j < 4; j++) {
          final curl = Path()..moveTo(center.dx, center.dy);
          for (int i = 0; i < 111; i++) {
            final q = center + Offset.fromDirection(j * 1.57 + i * .055 + enter, 1.5 * i);
            curl.lineTo(q.dx, center.dy + (q.dy - center.dy) * .69);
          }
          canvas.drawPath(curl, _pen(_blue, .11, 17));
          canvas.drawPath(curl, _pen(sea.foam, .53, 1.25));
        }
        for (int i = 0; i < 115; i++) {
          final radius = 6 + i * 1.21;
          final a = i * .132 + 1.54 * (1 - enter);
          sea.at(center + Offset(math.cos(a) * radius, math.sin(a) * radius * .62), .11 + i * .0036, () {
            _fish(canvas, Offset.zero, 1, i.isEven ? _blue : ink, .76);
          }, angle: a + 1.65);
        }
        _reef(canvas, Offset(w - 22, 1), 1.3 - approach, .57);
      case Ornament.local:
        _glow(canvas, Offset(w * .67, -67), 178, _blue.withAlpha(67));
        _waves(canvas, w, -29 + 35 * approach, 52, _blue, .24);
        _reef(canvas, Offset(w - 21, -2), 1.83 - 1.3 * approach, .62);
        _reef(canvas, const Offset(21, 1), 1.55 - swell, .39);
        sea.at(Offset(w * .57 + 33 * sway, -45 - 86 * swell), .86, sea._chest, angle: .32 * sway);
        final bubbles = _beat(arrival, .55, 1);
        _bubbles(canvas, Offset(w * .57 + 23 * sway, -108 - 41 * bubbles), .74 * bubbles);
      case Ornament.groups:
        canvas.drawRect(Rect.fromLTRB(0, -175, w, 0), sea.wash(-175, 0, [_blue.withAlpha(0), _blue.withAlpha(53)]));
        _reef(canvas, Offset(w - 45, 4), 2.17 - 1.4 * approach, .57);
        _reef(canvas, const Offset(8, 9), 1.77 - 1.1 * swell, .48);
        sea._jelly(Offset(w * .65 + 18 * sway, -96 * enter), 1.04, sway);
        sea._jelly(Offset(w * .76, -126 * enter), .63, sway);
        _shoal(canvas, Offset(w * .32 - 92 * swell, -31), 1.19, .75);
      default:
        _waves(canvas, w, -47, 100, _blue, .24);
        _reef(canvas, Offset(w - 39, -4), 2.2, .55);
        _bubbles(canvas, Offset(w - 113, -67), .75);
        _shoal(canvas, Offset(w * .35, -39), 1.26, .57);
    }
  }

  void _arch(Canvas canvas, double x, double y, double scale) {
    canvas.save();
    canvas.translate(x, y);
    canvas.scale(scale.abs());
    if (scale < 0) canvas.scale(-1, 1);
    final rock = Path()
      ..moveTo(0, 25)
      ..lineTo(0, -89)
      ..lineTo(23, -84)
      ..lineTo(32, -71)
      ..lineTo(67, -65)
      ..lineTo(85, -51)
      ..lineTo(98, -13)
      ..lineTo(113, -7)
      ..lineTo(116, 17)
      ..lineTo(76, 19)
      ..cubicTo(89, -45, 26, -68, 31, 17)
      ..close();
    canvas.drawPath(rock, Paint()..color = ink.withValues(alpha: .61));
    canvas.drawPath(
      Path()
        ..moveTo(0, -89)
        ..lineTo(23, -84)
        ..lineTo(32, -71)
        ..lineTo(67, -65)
        ..lineTo(85, -51),
      _pen(_coral, .78, 2.5),
    );
    canvas.restore();
  }

  void _deepWater(Canvas canvas, double w, double inset, double depth) {
    final rect = Rect.fromLTRB(0, -depth, w, inset);
    final ocean = _sea(0xff558da8, 0xff183655);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [ocean.withAlpha(0), _sea(0xffb5dfea, 0xff295170).withAlpha(96), _sea(0xffb2d9e8, 0xff295170), ocean],
          stops: const [0, .42, .7, 1],
        ).createShader(rect),
    );
    final random = math.Random(360);
    final ray = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [_foam.withValues(alpha: 0), _foam.withValues(alpha: .15), _foam.withValues(alpha: 0)],
        stops: const [0, .18, 1],
      ).createShader(Rect.fromLTWH(0, -255, w, 265));
    for (int i = 0; i < 15; i++) {
      final x = random.nextDouble() * w * 1.38;
      canvas.drawPath(
        Path()
          ..moveTo(x, -255)
          ..relativeLineTo(7 + random.nextDouble() * 29, 0)
          ..relativeLineTo(-169, 273)
          ..relativeLineTo(-75, 0)
          ..close(),
        ray,
      );
    }
    for (int i = 0; i < 11; i++) {
      final y = -249 + i * 2.8;
      canvas.drawPath(
        Path()
          ..moveTo(0, y)
          ..relativeCubicTo(w * .27, -29, w * .46, 23, w * .65, 0)
          ..relativeQuadraticBezierTo(w * .18, -16, w * .35, -5),
        _pen(_foam, .14 + random.nextDouble() * .34, .5 + random.nextDouble()),
      );
    }
    for (int i = 0; i < 84; i++) {
      canvas.drawCircle(
        Offset(random.nextDouble() * w, -224 + random.nextDouble() * 243),
        .4 + random.nextDouble(),
        Paint()..color = _foam.withValues(alpha: random.nextDouble() * .67),
      );
    }
  }

  void _cape(Canvas canvas, double w, double inset, double depth) {
    // 以海平面为原点，灯塔和日轮分开定位，避免宽屏拉长建筑。
    canvas.translate(0, -132);
    final bottom = 132 + inset;
    final sky = Rect.fromLTRB(0, 132 - depth, w, 0);
    final mist = _sea(0xffb7e0fa, 0xff142e57);
    final sun = _sea(0xffffac71, 0xfffff6dd);
    final stone = _sea(0xff53738b, 0xff0b1e3e);
    final moss = _sea(0xff779c87, 0xff255878);
    final x = _TideView.beaconX(w), lightX = w * .72;
    final brush = Paint();
    LinearGradient vertical(List<Color> colors) =>
        LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors);
    canvas.drawRect(
      sky,
      brush
        ..shader = vertical([
          mist.withAlpha(0),
          mist.withAlpha(64),
          mist.withAlpha(165),
          _sea(0xffc2e8fa, 0xff21457b),
          _sea(0xffffe1c8, 0xff6689bd),
        ]).createShader(sky),
    );
    _glow(canvas, Offset(lightX, -79), 120, _sea(0xffffdb9b, 0xffb3dcff).withValues(alpha: dark ? 0.53 : .92));
    final disc = Rect.fromCircle(center: Offset(lightX, -82), radius: 22);
    final sunPath = Path()..addOval(disc);
    canvas.drawPath(
      dark ? Path.combine(PathOperation.difference, sunPath, Path()..addOval(disc.shift(const Offset(-8, -6)))) : sunPath,
      Paint()..color = sun,
    );
    for (final (dx, dy, k) in const [(.41, -93.0, 1.0), (.47, -110.0, .62), (.52, -87.0, .47)]) {
      canvas.drawPath(
        Path()
          ..moveTo(w * dx - 11 * k, dy - 3 * k)
          ..relativeQuadraticBezierTo(7 * k, -2 * k, 11 * k, 3 * k)
          ..relativeQuadraticBezierTo(2 * k, -6 * k, 10 * k, -7 * k),
        _pen(dark ? _foam : stone, .85, 1.5 * k),
      );
    }
    final random = math.Random(84);
    double rand() => random.nextDouble();
    final detail = Paint();
    if (dark) {
      final lights = math.Random(83);
      for (int i = 0; i < 82; i++) {
        canvas.drawCircle(
          Offset(lights.nextDouble() * w, -177 + lights.nextDouble() * 125),
          lights.nextDouble() * .81 + .23,
          detail..color = _foam.withValues(alpha: lights.nextDouble() * .72),
        );
      }
    }
    for (final (u, y, k) in const [
      (.03, -88.0, 1.2),
      (.96, -78.0, 1.35),
      (.47, -52.0, .49),
      (.88, -27.0, .62),
      (.13, -12.0, 1.4),
      (.55, -7.0, .57),
    ]) {
      canvas.save();
      canvas.translate(w * u, y);
      canvas.scale(k);
      canvas.drawPath(
        Path()
          ..moveTo(-112, 0)
          ..quadraticBezierTo(-81, -5, -53, -10)
          ..quadraticBezierTo(-47, -23, -35, -22)
          ..quadraticBezierTo(-26, -41, 1, -17)
          ..quadraticBezierTo(11, -19, 20, -9)
          ..quadraticBezierTo(32, -13, 42, -7)
          ..lineTo(104, -2)
          ..quadraticBezierTo(12, 5, -112, 0),
        detail..color = _foam.withValues(alpha: dark ? 0.13 : .61),
      );
      canvas.drawLine(const Offset(-38, 5), const Offset(74, 2), _pen(_foam, .49, .8));
      canvas.restore();
    }
    canvas.drawPath(
      Path()
        ..moveTo(w, -43)
        ..relativeLineTo(-21, 14)
        ..relativeLineTo(-7, 14)
        ..relativeLineTo(-29, 5)
        ..relativeLineTo(-9, 6)
        ..relativeLineTo(-40, 4)
        ..lineTo(w, 0),
      detail..color = _sea(0xff89aebe, 0xff355678),
    );
    final water = Rect.fromLTWH(0, 0, w, bottom);
    canvas.drawRect(
      water,
      brush
        ..shader = vertical([_sea(0xff64b1d0, 0xff416ea2), _sea(0xff529db5, 0xff155083), _sea(0xff99cecc, 0xff275c76)])
            .createShader(water),
    );
    canvas.drawLine(Offset.zero, Offset(w, 0), _pen(_foam, .77));
    final ripple = _pen(_foam, .4);
    for (int i = 0; i < 240; i++) {
      final reflection = i < 100;
      final v = rand();
      final p = Offset(reflection ? lightX + (rand() - .55) * (28 + v * 65) : w * rand(), v * v * 111);
      ripple
        ..color = _foam.withValues(alpha: rand() * (reflection ? 0.71 : .29))
        ..strokeWidth = .38 + rand() * (reflection ? 1.5 : .77);
      canvas.drawLine(p, p + Offset(1 + rand() * (reflection ? 10 : 22), -v * .93), ripple);
    }
    for (int i = 0; i < 17; i++) {
      _star(canvas, Offset(lightX + (rand() - .56) * 97, 16 + rand() * 85), .9 + rand() * 2.6, _foam.withValues(alpha: .86));
    }
    // 沿浅滩铺开浪花，保留浮动导航栏下方的沙岸。
    for (int i = 0; i < 4; i++) {
      final y = 27 + i * 24.0;
      final breaker = Path()
        ..moveTo(w + 8, y)
        ..cubicTo(w * .84, y - 10, w * .79, y + 25, w * .56, y + 28)
        ..cubicTo(w * .36, y + 24, w * .25, y + 32, -10, y + 87);
      final wash = Path.from(breaker)
        ..lineTo(-10, bottom + 50)
        ..lineTo(w + 8, bottom + 50)
        ..close();
      canvas.drawPath(
        wash,
        detail..color = i == 3 ? _sea(0xffefddc4, 0xff315579) : _sea(0xff86ebdf, 0xff66e4ff).withValues(alpha: .19),
      );
      canvas.drawPath(breaker, _pen(_foam, .18, 3 + i * 2));
      canvas.drawPath(breaker, _pen(_foam, .56, .9));
      final contour = breaker.computeMetrics().first;
      for (int j = 0; j < 74; j++) {
        final point = contour.getTangentForOffset(rand() * contour.length)!.position;
        canvas.drawCircle(
          point.translate(0, (rand() - .6) * (i + 1) * 4),
          rand() * 1.25 + .16,
          detail..color = _foam.withValues(alpha: rand() * .78),
        );
      }
    }
    canvas.translate(x, 0);
    final left = -x - 2;
    canvas.drawPath(
      Path()
        ..moveTo(left, -51)
        ..lineTo(30, -31)
        ..quadraticBezierTo(53, -25, 57, -14)
        ..quadraticBezierTo(56, -3, 64, 2)
        ..lineTo(74, 6)
        ..lineTo(77, 21)
        ..quadraticBezierTo(101, 26, 103, 40)
        ..lineTo(34, 55)
        ..lineTo(left, 89)
        ..close(),
      detail..color = stone,
    );
    canvas.drawPath(
      Path()
        ..moveTo(left, -40)
        ..lineTo(34, -18)
        ..lineTo(62, -7)
        ..lineTo(77, 21)
        ..lineTo(63, 36)
        ..lineTo(24, 43)
        ..lineTo(17, 23)
        ..lineTo(-37, 6)
        ..lineTo(-54, -8)
        ..lineTo(left, -3),
      detail..color = _sea(0xff7599a8, 0xff1b3961),
    );
    canvas.drawPath(
      Path()
        ..moveTo(left, -54)
        ..quadraticBezierTo(-74, -43, -22, -42)
        ..quadraticBezierTo(41, -38, 63, -4)
        ..lineTo(34, -15)
        ..lineTo(-3, -15)
        ..lineTo(-43, -22)
        ..lineTo(left, -25),
      detail..color = moss,
    );
    canvas.drawPath(
      Path()
        ..moveTo(-91, -46)
        ..quadraticBezierTo(-49, -43, -47, -37)
        ..quadraticBezierTo(-27, -25, 0, -33),
      _pen(_sea(0xffebd4a2, 0xff7aa7b7), .92, 3),
    );
    for (int i = 0; i < 7; i++) {
      canvas.drawLine(Offset(24 + i * 5, -29 + i * 2.1), Offset(24 + i * 5, -23 + i * 2.1), _pen(stone, .89));
    }
    canvas.drawLine(const Offset(24, -29), const Offset(54, -16), _pen(stone, .92));
    for (final (dx, dy, k) in const [
      (-48.0, 73.0, 1.0),
      (29.0, 57.0, .64),
      (77.0, 45.0, .76),
      (115.0, 53.0, .37),
      (127.0, 50.0, .18),
    ]) {
      canvas.save();
      canvas.translate(dx, dy);
      canvas.scale(k);
      canvas.drawPath(
        Path()
          ..moveTo(-32, 0)
          ..lineTo(-14, -12)
          ..lineTo(-5, -13)
          ..lineTo(3, -22)
          ..lineTo(14, -18)
          ..lineTo(31, 0)
          ..close(),
        detail..color = stone,
      );
      canvas.drawPath(
        Path()
          ..moveTo(-6, -13)
          ..lineTo(3, -22)
          ..lineTo(14, -18)
          ..lineTo(19, -10)
          ..lineTo(6, -14),
        detail..color = _sea(0xff86aaac, 0xff467393),
      );
      canvas.drawPath(
        Path()
          ..moveTo(-38, 2)
          ..quadraticBezierTo(-19, -2, 6, 1)
          ..lineTo(40, 0)
          ..moveTo(-22, 6)
          ..lineTo(21, 5),
        _pen(_foam, .8, 1.3),
      );
      canvas.restore();
    }
    _beacon(canvas, const Offset(0, -35), .92);
    canvas.translate(-x, 0);
    canvas.drawPath(
      Path()
        ..moveTo(0, 49)
        ..lineTo(31, 88)
        ..lineTo(55, 99)
        ..lineTo(70, 117)
        ..lineTo(101, 135)
        ..lineTo(137, bottom + 10)
        ..lineTo(0, bottom + 10),
      detail..color = stone,
    );
    for (int i = 0; i < 23; i++) {
      final x = rand() * 84;
      final stem = Offset(x, 65 + x * .85 + rand() * 37);
      canvas.drawLine(stem, stem + Offset(7, rand() * 27), _pen(moss, .9, 2.3));
      canvas.drawCircle(
        stem,
        1 + rand() * 2.1,
        detail
          ..color = i % 3 == 0
              ? _foam
              : dark
              ? const Color(0xff6dcee8)
              : _coral,
      );
      canvas.drawCircle(stem, .81, detail..color = _foam);
    }
  }

  void _beacon(Canvas canvas, Offset p, double k) {
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.scale(k);
    final roof = _sea(0xffd95335, 0xffb8594a);
    final white = _sea(0xffffffeb, 0xffbad6ec);
    final navy = _sea(0xff224561, 0xff0a2141);
    final lamp = dark ? light : navy;
    final brush = Paint();
    void box(double x, double y, double w, double h, Color c) => canvas.drawRect(Rect.fromLTWH(x, y, w, h), brush..color = c);
    for (final (x, y, z) in const [(-44.0, -3.0, .84), (37.0, 10.0, .62)]) {
      canvas.save();
      canvas.translate(x, y);
      canvas.scale(z);
      box(-22, -15, 44, 15, white);
      canvas.drawPath(
        Path()
          ..moveTo(-27, -14)
          ..lineTo(-15, -27)
          ..lineTo(15, -27)
          ..lineTo(27, -14),
        brush..color = roof,
      );
      box(6, -31, 5, 9, navy);
      for (final dx in [-14.0, 0.0, 12.0]) {
        box(dx, -11, 5, 6, lamp);
      }
      canvas.restore();
    }
    canvas.drawPath(
      Path()
        ..moveTo(-16, 3)
        ..lineTo(-10, -79)
        ..lineTo(10, -79)
        ..lineTo(16, 3),
      brush..color = white,
    );
    box(-12, -55, 24, 16, roof);
    canvas.drawPath(
      Path()
        ..moveTo(-16, 3)
        ..lineTo(-10, -79)
        ..lineTo(0, -79)
        ..lineTo(-4, 3),
      brush..color = navy.withValues(alpha: .29),
    );
    box(-18, -2, 36, 5, navy);
    box(-4, -11, 8, 10, navy);
    box(-3, -68, 3, 6, navy);
    box(2, -31, 3, 6, navy);
    box(-15, -84, 30, 6, navy);
    box(-10, -101, 20, 18, navy);
    box(-7, -99, 14, 13, const Color(0xffffd995));
    canvas.drawPath(
      Path()
        ..moveTo(-13, -101)
        ..quadraticBezierTo(0, -122, 13, -101),
      brush..color = roof,
    );
    canvas.drawPath(
      Path()
        ..moveTo(-16, -84)
        ..lineTo(-16, -91)
        ..lineTo(16, -91)
        ..lineTo(16, -84)
        ..moveTo(-4, -100)
        ..lineTo(-4, -85)
        ..moveTo(4, -100)
        ..lineTo(4, -85)
        ..moveTo(0, -111)
        ..lineTo(0, -118)
        ..moveTo(-13, -101)
        ..lineTo(13, -101),
      _pen(navy, 1, 1.3),
    );
    canvas.drawCircle(const Offset(0, -118), 1.8, brush..color = _coral);
    const lampPoint = Offset(0, -92);
    if (dark) {
      canvas.drawPath(
        Path()
          ..moveTo(0, -92)
          ..lineTo(279, -141)
          ..lineTo(279, -64),
        Paint()
          ..shader = const LinearGradient(colors: [Color(0xa6ffdc9a), Color(0x00fff5be)])
              .createShader(const Rect.fromLTWH(0, -140, 279, 80)),
      );
    }
    _glow(canvas, lampPoint, dark ? 44 : 15, light.withValues(alpha: .81));
    _star(canvas, lampPoint, dark ? 7 : 4, const Color(0xfffff7d9));
    canvas.restore();
  }
}
