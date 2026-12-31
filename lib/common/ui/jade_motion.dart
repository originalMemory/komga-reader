part of 'landscape.dart';

Widget _jadeStage(_Scenery art, _Cut cut, double t, Widget a, Widget b, Widget frontA, Widget frontB) {
  final water = cut == _Cut.settingsHome || cut == _Cut.footprintsSettings;
  final p = _beat(t, cut == _Cut.settingsHome ? .36 : .23, .79);
  final close = _beat(t, water ? .34 : .12, .83);
  final dir = cut == _Cut.librarySettings || cut == _Cut.libraryFootprints ? -1.0 : 1.0;
  Widget layer(Widget child, double move, {bool near = false}) {
    final vertical = water || cut == _Cut.homeFootprints;
    final scale = 1 + move.abs() * (near ? .09 : .055);
    final distance = near ? .043 : .025;
    return FractionalTranslation(
      translation: Offset(dir * move * distance * (vertical ? .27 : 1), vertical ? distance * .65 * move.abs() : 0),
      child: Transform.scale(alignment: Alignment.bottomCenter, scale: scale, child: child),
    );
  }

  return Stack(
    fit: StackFit.expand,
    children: [
      ..._crossfadeScene(art, p, layer(a, p), layer(b, p - 1), cut),
      // 远景插入或移除时，Stack 仍按场景复用近景快照。
      if (close < 1) Opacity(key: ValueKey(cut.a), opacity: 1 - close, child: layer(frontA, close, near: true)),
      if (close > 0) Opacity(key: ValueKey(cut.b), opacity: close, child: layer(frontB, close - 1, near: true)),
      RepaintBoundary(child: CustomPaint(painter: _JadeFlow(art, cut, t))),
    ],
  );
}

class _JadeFlow extends CustomPainter {
  final _Scenery art;
  final _Cut cut;
  final double t;
  const _JadeFlow(this.art, this.cut, this.t);
  @override
  void paint(Canvas canvas, Size size) => _Jade(art, canvas).paint(size, cut: cut, t: t);
  @override
  bool shouldRepaint(_JadeFlow old) => old.cut != cut || old.t != t || art.shouldRepaint(old.art);
}

extension _WaterPath on _Jade {
  void _movement(double w, double x, _Cut? cut, double t) {
    final start = cut?.a ?? art.ornament, end = cut?.b ?? start;
    final p = _beat(t, .13, .87);
    final crest = p == 1 ? 0.0 : math.sin(p * math.pi);
    double visible(Ornament scene) => start == scene
        ? 1 - p
        : end == scene
        ? p
        : 0;
    final creek = visible(Ornament.footprints), spring = visible(Ornament.settings);
    final basin = Offset(x + 23, -84);
    final mass = creek + spring;
    if (mass > 0) {
      final shape = spring / mass;
      final center = Offset.lerp(stonePoint(x, 0), basin, shape)!;
      at(center + Offset(0, (1 - mass) * 64), mass, () => _vessel(Offset.zero, shape));
    }
    if (spring > 0) {
      final fall = cut == _Cut.settingsHome ? _beat(t, .06, .36) : 0.0;
      final drop = basin + Offset(0, -66 + 66 * fall * fall);
      if (fall < 1) {
        at(drop, spring, () {
          final shape = Path()
            ..moveTo(0, -6)
            ..quadraticBezierTo(-7, 5, 0, 5)
            ..quadraticBezierTo(7, 5, 0, -6);
          c.drawPath(shape, fill(jade));
          c.drawPath(shape, pen(haze, .92));
          c.drawCircle(const Offset(-1, 2), 1, fill(haze));
        });
      }
    }
    final leafFlight = cut == _Cut.libraryFootprints;
    if (creek > 0 || leafFlight) {
      final from = Offset(52, -157), to = Offset(x + 47, -54);
      final leaf = leafFlight ? Offset.lerp(from, to, p)! + Offset(-36 * math.sin(p * math.pi * 2), -44 * crest) : to;
      _maple(c, leaf, leafFlight ? 11 * (_beat(t, 0, .2) + .48 * crest) : 11 * creek, .67 + crest * 3, maple);
      _maple(c, Offset(x - 19, -97), 7 * creek, -.27, honeyLeaf);
    }
    if (t == 0 || t == 1) return;
    switch (cut) {
      case _Cut.homeLibrary:
        // 日轮收成阁灯，水下碎光沿同一条轴靠岸。
        final sun = Offset.lerp(Offset(x + 82, -188), Offset(x + 74, -134), p)!;
        art._glow(c, sun, 43, light.withValues(alpha: crest * .74));
        c.drawCircle(sun, 13 - 9 * p, fill(light, crest));
        for (var i = 0; i < 4; i++) {
          final point = Offset((i.isEven ? p : 1 - p) * w, -127 + i * 26.0);
          c.save();
          c.translate(point.dx, point.dy);
          c.scale(1, .23);
          art._glow(c, Offset.zero, w * .65, tone(0xfffffcf4, 0xff89a6b6).withValues(alpha: crest * (art.dark ? .045 : .10)));
          c.restore();
        }
      case _Cut.libraryFootprints:
        final drift = _beat(t, .65, .95);
        if (drift > 0) ripples(Offset(x + 47, -54), 63 * drift, math.sin(math.pi * drift));
      case _Cut.footprintsSettings:
        for (var i = 0; i < 3; i++) {
          final source = stonePoint(x, i / 5);
          ripples(Offset.lerp(source, basin, p)!, 61 - 24 * p, crest);
        }
      case _Cut.settingsHome:
        for (var i = 0; i < 3; i++) {
          final spread = _beat(t, .34 + i * .061, .89 + i * .05);
          if (spread > 0) ripples(basin, 16 + spread * w * .83, math.sin(spread * math.pi));
        }
      case _Cut.homeFootprints:
        for (var i = 0; i < 6; i++) {
          final u = i / 5;
          final wake = _beat(t, .12 + i * .074, .53 + i * .08);
          if (wake > 0) {
            ripples(stonePoint(x, u), wake * 82, math.sin(wake * math.pi));
          }
        }
      case _Cut.librarySettings:
        for (var i = 0; i < 7; i++) {
          final u = _beat(t, .03 + i * .042, .71 + i * .043);
          at(Offset(w * (.13 + .76 * u), -189 + i * 18 + 22 * math.sin(i + 6 * u)), math.sin(math.pi * u), () {
            c.drawPath(
              Path()
                ..moveTo(-16, 0)
                ..quadraticBezierTo(-5, -8, 16, 0)
                ..quadraticBezierTo(0, 4, -16, 0),
              fill(greenLeaf, .72),
            );
          }, angle: 4 * u + i);
        }
      case null:
        break;
    }
  }
}

void _maple(Canvas c, Offset point, double radius, double angle, Color color) {
  if (radius <= 0) return;
  c.save();
  c.translate(point.dx, point.dy);
  c.rotate(angle);
  c.scale(radius / 10);
  final leaf = Path();
  for (var j = -3; j <= 3; j++) {
    final a = j * .72 - math.pi / 2;
    final tip = Offset.fromDirection(a, 11 - j.abs() * 1.4);
    final notch = Offset.fromDirection(a + .36, 4.3);
    leaf.lineTo(tip.dx, tip.dy);
    leaf.lineTo(notch.dx, notch.dy);
  }
  c.drawPath(leaf, Paint()..color = color);
  c.drawLine(
    const Offset(0, 1),
    const Offset(-2, 10),
    Paint()
      ..color = color
      ..strokeWidth = .81,
  );
  c.drawLine(
    const Offset(0, 2),
    const Offset(0, -8),
    Paint()
      ..color = const Color(0x96ffe2ae)
      ..strokeWidth = .61,
  );
  c.restore();
}

/// 取书时只在封面外沿留下两段水纹和一枚迟落的枫叶。
class JadeCoverRipple extends CustomPainter {
  final double t;
  const JadeCoverRipple(this.t);
  @override
  void paint(Canvas canvas, Size size) {
    final lift = math.sin(t * math.pi);
    final ink = const Color(0xff5d9e92);
    final center = Offset(size.width * .5, size.height * .94);
    for (var i = 0; i < 3; i++) {
      final r = size.width * (.53 + t * .34 - i * .08);
      final ellipse = Rect.fromCenter(center: center, width: r * 2, height: r * .42);
      canvas.drawArc(
        ellipse,
        .12,
        2.89,
        false,
        Paint()
          ..color = ink.withValues(alpha: lift * (.7 - .15 * i))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1 + i * .4,
      );
    }
    final p = Offset(size.width + lift * 26, size.height * (.19 + t * .61));
    _maple(canvas, p, lift * 11, -.4 + t * 3.2, const Color(0xffc57747));
  }

  @override
  bool shouldRepaint(JadeCoverRipple old) => old.t != t;
}
