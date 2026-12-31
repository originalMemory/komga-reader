part of 'landscape.dart';

Widget _orreryStage(_Scenery art, _Cut cut, double t, Widget a, Widget b) {
  final p = _beat(t, .34, .66);
  final zoom = switch (cut) {
    _Cut.settingsHome || _Cut.homeLibrary => .13,
    _Cut.librarySettings => .09,
    _ => .09,
  };
  Widget sky(Widget layer, double move) =>
      Transform.scale(scale: 1 + zoom * move, alignment: const Alignment(0, .72), child: layer);
  return Stack(
    fit: StackFit.expand,
    children: [
      ..._crossfadeScene(art, p, sky(a, _beat(t, .08, .66)), sky(b, 1 - _beat(t, .34, .92))),
      CustomPaint(painter: _OrreryMotion(art, cut, t)),
    ],
  );
}

class _OrreryMotion extends CustomPainter {
  final _Scenery art;
  final _Cut cut;
  final double t;
  const _OrreryMotion(this.art, this.cut, this.t);
  @override
  void paint(Canvas canvas, Size size) => _Orrery(art, canvas).paint(size, cut: cut, t: t);
  @override
  bool shouldRepaint(_OrreryMotion old) => old.cut != cut || old.t != t || art.shouldRepaint(old.art);
}

extension _OrreryStory on _Orrery {
  static const globe = Offset(-21, -119), book = Offset(0, -72), chart = Offset(-8, -88);
  static const moon = Offset(0, -137), system = Offset(0, -161);
  static const gold = _Orrery.gold, ivory = _Orrery.ivory, blue = _Orrery.blue;

  Offset _plate(double u) => Offset((69 - 32 * u) * math.sin(u * 7 - 1) + u * 41, -27 - 187 * u);

  void _story(_Cut? cut, double t) {
    final start = cut?.a ?? art.ornament;
    final end = cut?.b ?? start;
    final p = _beat(t, .19, .81);
    final peak = p == 1 ? 0.0 : math.sin(p * math.pi);
    double weight(Ornament scene) => start == scene
        ? 1 - p
        : end == scene
        ? p
        : 0;
    final home = weight(Ornament.home), library = weight(Ornament.library);
    final map = weight(Ornament.footprints), phase = weight(Ornament.settings);
    final turning = cut == _Cut.homeLibrary;
    final unfold = cut == _Cut.libraryFootprints;
    final seek = cut == _Cut.footprintsSettings;
    final comet = cut == _Cut.homeFootprints;
    final align = cut == _Cut.librarySettings;
    if (home > 0) at(globe, () => _mount(home), scale: home * .9);
    if (library > 0) {
      final open = turning ? library : 1.0;
      at(
        book + Offset(0, 63 * (1 - library)),
        () {
          c.scale(.24 + .76 * open, 1);
          art._starBook(c);
        },
        scale: library * 1.07,
        angle: unfold ? -.17 * peak : 0,
      );
    }
    // 星河踏盘的椭圆逐个抬起，在同一条弧上转正为月相。
    if (map + phase > 0) {
      final blend = phase / (map + phase);
      for (int j = 6; j >= 0; j--) {
        final u = j / 6;
        final angle = (j - 3) * .36;
        final plate = _plate(u);
        final dial = moon + Offset(195 * math.sin(angle), 12 - 85 * math.cos(angle));
        final f = _beat(blend, .14 * u, .84 + .16 * u);
        final atDial = Offset.lerp(plate, dial, f)!;
        final radius = (39 - 24 * u) * (1 - f) + 9 * f;
        at(
          atDial,
          () {
            c.scale(1, .48 + .52 * f);
            c.drawCircle(Offset.zero, radius, metal(-radius, radius));
            c.drawCircle(Offset.zero, radius * .84, fill(Color.lerp(blue, brass, f)!));
            if (f < 1) {
              at(Offset.zero, () => _ticks(32, 24, angle + f), scale: radius / 34);
              for (int m = 0; m < j + 3; m++) {
                final v = Offset.fromDirection(m * math.pi * 2 / (j + 3), radius * .58);
                c.drawLine(Offset.zero, v, line(gleam.withValues(alpha: 1 - f), 1.1));
                c.drawCircle(v, radius * .095, fill(ivory.withValues(alpha: 1 - f)));
              }
              star(Offset.zero, 6 * (1 - f));
            }
            if (f == 0) return;
            final disk = Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: radius * .85));
            final offset = (j < 3 ? -1 : 1) * radius * (1.85 - (j - 3).abs() * .45);
            c.drawPath(
              Path.combine(PathOperation.difference, disk, disk.shift(Offset(offset, 0))),
              fill(ivory.withValues(alpha: f)),
            );
          },
          scale: map + phase,
          angle: peak * .18,
        );
      }
    }
    // 观星台和古籍的主星移到月心，星环退到月相刻度后方。
    final origin = switch (cut) {
      _Cut.settingsHome => globe,
      _Cut.librarySettings => system,
      _Cut.footprintsSettings => chart,
      _ => Offset.lerp(globe, system, library)!,
    };
    final point = Offset.lerp(origin, moon, phase)! + Offset(0, align ? -48 * peak : 0);
    final zoom = turning ? .18 * peak : 0.0;
    final size = .9 * (home + library + zoom) + phase;
    at(point, () {
      if (phase < 1 && !seek) _orbits(library, turning ? p : 0, phase);
      if (phase > 0) {
        for (int j = -4; j <= 4; j++) {
          final a = j * .32 * phase;
          at(
            const Offset(0, 90),
            () {
              final blade = Path()
                ..moveTo(0, 0)
                ..quadraticBezierTo(-32, -41, 0, -94)
                ..quadraticBezierTo(32, -41, 0, 0);
              c.drawPath(blade, gradient(-94, 0, [ivory.withAlpha(193), tone(0xffd2aad1, 0xff847aa9), brass]));
              c.drawPath(blade, line(brass, 1.4));
              c.drawLine(Offset.zero, const Offset(0, -87), line(ivory.withAlpha(130)));
            },
            scale: phase * (.74 + .05 * j.abs()),
            angle: a,
          );
        }
        _phases(phase, seek ? peak : 0, 42 - 11 * library);
      }
    }, scale: size);
    if (comet && peak > 0) {
      Offset position(double u) => Offset(64 - 213 * u, -165 - 48 * u - 110 * math.sin(u * math.pi));
      for (var i = 0; i < 58; i++) {
        final u = i / 58;
        final point = position(p - u * .37);
        c.drawCircle(
          point + Offset(0, math.sin(i * 4) * u * 13),
          peak * 3.7 * (1 - u),
          fill(gleam.withValues(alpha: peak * (1 - u) * .89)),
        );
      }
      star(position(p), 16 * peak);
    }
  }

  void _ticks(double radius, int n, double tilt) {
    final edge = metal(-radius, radius)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    c.drawCircle(Offset.zero, radius, edge);
    c.drawCircle(Offset.zero, radius - 9, line(brass, 1));
    for (var i = 0; i < n; i++) {
      final angle = tilt + i * 2 * math.pi / n;
      c.drawLine(
        Offset.fromDirection(angle, radius - 1),
        Offset.fromDirection(angle, radius - (i % 4 == 0 ? 9 : 5)),
        line(brass, 1.1),
      );
    }
  }

  void _mount(double amount) {
    final support = Path()
      ..moveTo(-62, 94)
      ..quadraticBezierTo(-20, 92, -15, 73)
      ..lineTo(15, 73)
      ..quadraticBezierTo(22, 93, 62, 94)
      ..close();
    c.drawPath(support, metal(72, 95));
    bar(-72, 93, 144, 8, metal(93, 101));
    c.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: 90),
      -.3,
      math.pi + .60,
      false,
      metal(-30, 90)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    for (final side in [-1, 1]) {
      final p = Offset(side * 85, -25);
      c.drawCircle(p, 8, fill(blue));
      c.drawCircle(p, 5, fill(gold));
    }
    _ticks(78, 80, (1 - amount) * 2);
  }

  void _orbits(double library, double spin, double phase) {
    final main = 42 - library * 11;
    final rotation = spin * math.pi * 2;
    final planet = Rect.fromCircle(center: Offset.zero, radius: main);
    void arcs(bool front) {
      for (var j = 0; j < 3; j++) {
        final angle =
            const [-.43, .67, -1.29][j] * (1 - library) +
            const [-.19, .24, -.61][j] * library +
            rotation * (j.isEven ? 1 : -1);
        at(Offset.zero, () {
          final rx = const [111.0, 82.0, 72.0][j] + library * (j == 0 ? 26 : 7);
          final ry = 22 + j * 4 + 11 * math.sin(rotation + j);
          final ring = Rect.fromLTRB(-rx, -ry, rx, ry);
          final arc = front ? 0.0 : math.pi;
          c.drawArc(ring, arc, math.pi, false, line(brass.withAlpha(164), j == 0 ? 2.5 : 1.1));
          c.drawArc(ring, arc, math.pi, false, line(ivory.withAlpha(161), j == 0 ? 1.1 : .5));
          if (j == 0) c.drawArc(ring.inflate(5), arc, math.pi, false, line(brass.withAlpha(155), .74));
          final a = const [.5, 3.64, 1.2][j] + rotation;
          if ((math.sin(a) > 0) == front) {
            final spot = Offset(rx * math.cos(a), ry * math.sin(a));
            art._planet(c, spot, j == 0 ? 12 : 7);
          }
        }, angle: angle);
      }
    }

    if (phase < 1) at(Offset.zero, () => arcs(false), scale: 1 - phase);
    art._planet(c, Offset.zero, main);
    c.save();
    c.clipPath(Path()..addOval(planet));
    c.rotate(-.36 + rotation);
    for (var i = -4; i <= 4; i++) {
      final y = i * 7.0;
      c.drawPath(
        Path()
          ..moveTo(-48, y)
          ..relativeCubicTo(32, 15, 57, -3, 97, 6),
        line(gleam.withAlpha((73 * (1 - phase)).round()), i.isEven ? 1 : 3),
      );
    }
    c.restore();
    if (phase < 1) at(Offset.zero, () => arcs(true), scale: 1 - phase);
    final light = library * (1 - phase);
    if (light > 0) {
      star(const Offset(0, 51), 8 * light);
      for (var i = 0; i < 7; i++) {
        star(Offset(math.sin(i * 3) * 24, 59 + i * 5), light * (2 + i % 3));
      }
    }
  }

  void _atlas(double fold) {
    // 星图从两根卷轴之间露出，刻度和星座保持原比例。
    c.save();
    if (fold > 0) c.clipRect(Rect.fromLTRB(-119 + 96 * fold, -48, 130 - 96 * fold, 72));
    bar(-115, -39, 245, 106, fill(blue.withAlpha(35)), 9);
    bar(
      -119,
      -44,
      239,
      105,
      gradient(-44, 61, [tone(0xffdac5b4, 0xff867086), tone(0xfffaf0df, 0xffaa9286), tone(0xffdac9c5, 0xff70617d)]),
      8,
    );
    bar(-114, -39, 229, 95, line(_Orrery.copper, .8), 7);
    c.restore();
    final edge = 119 - 96 * fold;
    for (final x in [-edge, edge]) {
      bar(x - 9, -48, 18, 112, metal(-48, 64), 7);
      for (final y in [-43.0, 46.0]) {
        bar(x - 9, y, 18, 5, fill(blue));
        bar(x - 9, y + 2, 18, 1, fill(gold));
      }
      c.drawCircle(Offset(x, 60), 7, fill(_Orrery.copper));
      c.drawCircle(Offset(x, 60), 4, fill(gold));
    }
    c.save();
    if (fold > 0) c.clipRect(Rect.fromLTRB(-edge, -44, edge, 61));
    for (var i = 0; i < 72; i++) {
      final a = i * math.pi / 36;
      c.drawLine(
        Offset.fromDirection(a, 36),
        Offset.fromDirection(a, i % 3 == 0 ? 31 : 34),
        line(_Orrery.copper.withAlpha(135), .82),
      );
    }
    c.drawCircle(Offset.zero, 37, line(_Orrery.copper.withAlpha(126), .75));
    for (var i = 0; i < 8; i++) {
      final p = Offset.fromDirection(math.pi * i / 4, 36);
      c.drawLine(Offset.zero, p, line(_Orrery.copper.withAlpha(123), .63));
    }
    // 星图从左至右为北斗、猎户和仙后的简化连线。
    void constellation(double x, List<Offset> points) {
      at(Offset(x, 5), () {
        c.drawPath(Path()..addPolygon(points, false), line(_Orrery.enamel, 1.15));
        for (final p in points) {
          c.drawCircle(p, 2.5, fill(_Orrery.copper));
          c.drawCircle(p, 1.3, fill(ivory));
        }
      });
    }

    constellation(-66, const [
      Offset(-25, -16),
      Offset(-12, -12),
      Offset(-5, -3),
      Offset(4, 1),
      Offset(6, 16),
      Offset(23, 13),
      Offset(21, -3),
      Offset(4, 1),
    ]);
    constellation(0, const [Offset(-16, -22), Offset(15, -17), Offset(6, -4), Offset(0, 0), Offset(-6, 4), Offset(-16, -22)]);
    constellation(0, const [Offset(-6, 4), Offset(-14, 21), Offset(19, 20), Offset(6, -4)]);
    constellation(64, const [Offset(-22, -13), Offset(-12, 12), Offset(1, -4), Offset(10, 12), Offset(21, -13)]);
    c.restore();
    at(Offset(107 - 96 * fold, -26), () {
      for (final side in [-1, 1]) {
        at(Offset.zero, () {
          bar(-3, 0, 6, 76, fill(blue));
          bar(-1.7, 0, 3.4, 76, metal(0, 76));
          c.drawLine(const Offset(0, 66), const Offset(0, 84), line(blue, 2));
        }, angle: side * (1 - fold) * .32);
      }
      c.drawCircle(Offset.zero, 8, fill(blue));
      c.drawCircle(Offset.zero, 5, fill(gold));
    }, angle: -.15);
  }

  void _phases(double phase, double sweep, double r) {
    final arc = Rect.fromLTWH(-195, -73, 390, 170);
    final tint = brass.withValues(alpha: .5 * phase);
    for (final d in [0.0, 6.0]) {
      c.drawArc(arc.inflate(d), math.pi + .15, math.pi - .3, false, line(tint, .8));
    }
    for (var i = -24; i <= 24; i++) {
      final a = i * .056;
      final p = Offset(195 * math.sin(a), 12 - 85 * math.cos(a));
      c.drawLine(p, p + Offset.fromDirection(a - math.pi / 2, i % 4 == 0 ? 8 : 3), line(tint, .88));
    }
    if (art.ornament == Ornament.calendar) {
      for (final side in [-1, 1]) {
        for (var i = 0; i < 3; i++) {
          final a = (.42 + i * .34) * phase;
          final point = Offset(side * 195 * math.sin(a), 12 - 85 * math.cos(a));
          final radius = (9.0 - i) * phase;
          final circle = Path()..addOval(Rect.fromCircle(center: point, radius: radius));
          c.drawPath(circle, fill(tone(0xffd1c5cc, 0xff645d83)));
          c.drawPath(
            Path.combine(PathOperation.difference, circle, circle.shift(Offset(side * radius * (1.36 - .41 * i), 0))),
            fill(ivory),
          );
        }
      }
    }
    final disk = Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: r));
    art._glow(c, Offset.zero, 86, gold.withValues(alpha: .37 * phase));
    c.drawPath(
      disk,
      gradient(-r, r, [
        tone(0xffc8bfda, 0xff585278).withValues(alpha: phase),
        tone(0xffdcd6e5, 0xff3b395c).withValues(alpha: phase),
      ]),
    );
    final shadow = disk.shift(Offset(-17 * phase, -11 * phase));
    c.drawPath(Path.combine(PathOperation.difference, disk, shadow), gradient(-r, r, [ivory, gold, ivory]));
    c.drawCircle(Offset.zero, r + 6, line(tint, .7));
    final mark = Offset.fromDirection(-1.82 + .9 * sweep, 49);
    star(mark, 6 * phase);
    for (final dx in [-1, 1]) {
      final p = Offset(dx * 127, 4);
      c.drawLine(p, Offset(dx * 45, 4), line(tint, .8));
      star(p, 5 * phase);
    }
    c.drawLine(const Offset(0, 49), const Offset(0, 74), line(tint, .9));
    star(const Offset(0, 76), 6 * phase);
  }
}

/// 两半星轨共享坐标系，行星经过书脊时在封面前后换层。
class CoverOrbit extends CustomPainter {
  final double t;
  final bool front;
  const CoverOrbit(this.t, {required this.front});

  @override
  void paint(Canvas canvas, Size size) {
    if (t == 0 || t == 1) return;
    final strength = math.sin(math.pi * t);
    final unit = (size.width / 120).clamp(.75, 1.45);
    final a = size.width * .52 + 34 * unit * strength, b = size.height * .13;
    final tint = _Orrery.gold.withValues(alpha: strength);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6 * unit
      ..color = tint;
    canvas.save();
    canvas.translate(size.width * .5, size.height * .73);
    canvas.rotate(-.31);
    final orbit = Rect.fromLTRB(-a, -b, a, b);
    final start = front ? 0.0 : math.pi;
    canvas.drawArc(orbit, start, math.pi, false, pen);
    canvas.drawArc(orbit.inflate(4 * unit), start, math.pi, false, pen..strokeWidth = .63 * unit);
    final dot = Paint();
    for (var i = 0; i < 2; i++) {
      final angle = t * math.pi * 2 + math.pi * i - .69;
      if ((math.sin(angle) > 0) != front) continue;
      final p = Offset(a * math.cos(angle), b * math.sin(angle));
      final radius = (i == 0 ? 6.5 : 4.5) * unit * strength;
      canvas.drawCircle(
        p,
        radius,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-.47, -.62),
            radius: .86,
            colors: [_Orrery.ivory, Color(0xffd19975), _Orrery.enamel],
          ).createShader(Rect.fromCircle(center: p, radius: radius)),
      );
      canvas.drawCircle(p, radius, pen);
    }
    for (var i = 0; i < 8; i++) {
      final angle = start + math.pi * (i + .5) / 8;
      final point = Offset((a + 10) * math.cos(angle), (b + 9) * math.sin(angle));
      final r = i % 3 == 0 ? 4.6 : 1.45;
      canvas.drawOval(Rect.fromCenter(center: point, width: 1.7, height: 2 * r), dot..color = tint);
      if (r > 2) canvas.drawOval(Rect.fromCenter(center: point, width: 1.4 * r, height: 1.7), dot);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(CoverOrbit old) => old.t != t || old.front != front;
}
