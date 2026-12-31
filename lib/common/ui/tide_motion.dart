part of 'landscape.dart';

Widget _tideStage(_Scenery art, _Cut cut, double t, Widget a, Widget b, Widget frontA, Widget frontB) {
  final p = _beat(t, .32, .68);
  final swell = math.sin(math.pi * t);
  final wave = cut == _Cut.homeLibrary || cut == _Cut.homeFootprints;
  final zoom = switch (cut) {
    _Cut.librarySettings => .05,
    _Cut.footprintsSettings => .22,
    _Cut.libraryFootprints => .16,
    _ => .14,
  };
  Widget move(Widget layer, double amount) =>
      Transform.scale(alignment: Alignment.bottomCenter, scale: 1 + zoom * amount, child: layer);
  return Stack(
    fit: StackFit.expand,
    children: [
      if (p < 1) Opacity(opacity: 1 - _beat(t, .49, .68), child: move(a, _beat(t, 0, .65))),
      if (wave && t > .13 && t < .68)
        ClipPath(clipper: _Waterline(art.bottomInset, cut, t), child: move(b, 1 - p))
      else if (p > 0)
        Opacity(opacity: p, child: move(b, 1 - p)),
      CustomPaint(painter: _TideAction(art, cut, t)),
      if (p < 1 && cut.a != Ornament.home) Opacity(opacity: 1 - p, child: move(frontA, swell)),
      if (p > 0 && cut.b != Ornament.home)
        Opacity(
          opacity: p,
          child: Transform.scale(alignment: Alignment.bottomCenter, scale: 1 + .09 * (1 - p), child: frontB),
        ),
      if (wave || cut == _Cut.settingsHome) CustomPaint(painter: _TideAction(art, cut, t, over: true)),
    ],
  );
}

class _Waterline extends CustomClipper<Path> {
  final double inset, t;
  final _Cut cut;
  const _Waterline(this.inset, this.cut, this.t);

  static Path crest(double w, double height, _Cut cut, double t) {
    final u = _beat(t, .13, .68);
    final y = 200 - (height + 232) * u;
    final bend = cut == _Cut.homeLibrary ? 47.0 : 92.0;
    return Path()
      ..moveTo(-2, y)
      ..cubicTo(w * .23, y - bend * 2, w * .53, y + bend, w * .77, y - bend * .42)
      ..quadraticBezierTo(w * .93, y - bend, w + 2, y - bend * .77);
  }

  @override
  Path getClip(Size size) {
    final k = _TideView.scale(size, inset);
    if (k <= 0) return Path();
    final w = size.width / k;
    final path = crest(w, (size.height - inset) / k, cut, t)
      ..lineTo(w + 2, inset / k + 2)
      ..lineTo(-2, inset / k + 2)
      ..close();
    return path.transform(
      (Matrix4.identity()
            ..translateByDouble(0, size.height - inset, 0, 1)
            ..scaleByDouble(k, k, 1, 1))
          .storage,
    );
  }

  @override
  bool shouldReclip(_Waterline old) => old.t != t || old.inset != inset || old.cut != cut;
}

class _TideAction extends CustomPainter {
  final _Scenery art;
  final _Cut cut;
  final double t;
  final bool over;
  const _TideAction(this.art, this.cut, this.t, {this.over = false});

  @override
  void paint(Canvas canvas, Size size) {
    final k = _TideView.scale(size, art.bottomInset);
    if (k <= 0) return;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(0, size.height - art.bottomInset);
    canvas.scale(k);
    final sea = _TideView(art, canvas, size.width / k, art.bottomInset / k);
    if (t == 0 || t == 1) {
      if (!over) sea.still(t == 0 ? cut.a : cut.b);
    } else if (over) {
      sea._overlay(cut, t, (size.height - art.bottomInset) / k);
    } else {
      sea._actors(cut, t);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TideAction old) => old.t != t || old.cut != cut || old.over != over || art.shouldRepaint(old.art);
}

extension _TideMotion on _TideView {
  void still(Ornament page) {
    _current(page, page, 0);
    switch (page) {
      case Ornament.home:
        _breach(0);
      case Ornament.library:
        _pod(0, 0);
      case Ornament.footprints:
        _jelly(pool, .78, 0);
        _spiral(conch, 1, 0);
      case Ornament.settings:
        _pod(1, 0);
        _spiral(dial, 1, 1);
      default:
        break;
    }
  }

  void _actors(_Cut cut, double t) {
    final p = _beat(t, .18, .82), peak = math.sin(p * math.pi);
    _current(cut.a, cut.b, p);
    switch (cut) {
      case _Cut.homeLibrary:
        // 只画一条鲸，从跃出水面到转身潜入。浪花单独跟随水线。
        final dive = _beat(t, .01, .95);
        final center =
            Offset.lerp(fluke + const Offset(-25, -40), Offset(x + 14, -115), dive)! + Offset(-48 * peak, 87 * peak);
        c.save();
        if (t < .5) c.clipRect(Rect.fromLTRB(0, -400, w, fluke.dy + 4 + 340 * _beat(t, 0, .49)));
        at(
          center,
          .86 + (1.10 * math.min(1.2, w / 390) - .86) * dive,
          () => _whale(peak),
          angle: -.84 + .65 * dive + 1.15 * peak,
        );
        c.restore();
        _breach(_beat(t, .02, .48), sprayOnly: true);
        if (p > 0) _pod(0, 1 - p, whale: false);
      case _Cut.homeFootprints:
        _breach(_beat(t, .02, .48));
        final enter = _beat(t, .43, .94);
        _jelly(pool + Offset(28 * (1 - enter), -76 * (1 - enter)), .78 * enter, peak);
        _spiral(conch, enter, 0);
      case _Cut.libraryFootprints:
        final dive = _beat(t, .03, .61);
        // 先收伞上浮，再随视角落入潮池；主水母只有一只。
        _pod(0, dive, lead: false);
        _jelly(Offset.lerp(medusa, pool, p)! + Offset(-112 * peak, -72 * peak), 1.03 - .25 * p + .43 * peak, peak);
        _spiral(conch, _beat(t, .57, .93), 0);
      case _Cut.footprintsSettings:
        _jelly(pool, .78 * (1 - p), peak);
        if (p > 0) _pod(1, 1 - p);
        _spiral(Offset.lerp(conch, dial, p)! + Offset(82 * peak, -100 * peak), 1 + .72 * peak, p);
      case _Cut.settingsHome:
        _pod(1, p);
        _spiral(dial, 1 - p, 1);
        _breach(1 - _beat(t, .54, .99));
      case _Cut.librarySettings:
        _pod(p, 0, approach: peak);
        _spiral(dial, _beat(t, .61, .96), 1);
    }
  }

  void _overlay(_Cut cut, double t, double height) {
    final p = _beat(t, .12, .88), peak = math.sin(math.pi * p);
    if (cut == _Cut.settingsHome) {
      final source = Offset.lerp(lamp, Offset(_TideView.beaconX(w), -251.64), p)!;
      final gold = sea(0xffffebaa, 0xffffbc66);
      final angle = -.32 + 1.34 * peak;
      at(source, peak, () {
        c.drawPath(
          Path()
            ..moveTo(0, 0)
            ..lineTo(w, -115)
            ..lineTo(w, 55)
            ..close(),
          fill(gold.withValues(alpha: .14 * peak)),
        );
        art._glow(c, Offset.zero, 106, gold.withValues(alpha: .42 * peak));
        art._glow(c, Offset.zero, 36, foam.withValues(alpha: .74 * peak));
      }, angle: angle);
    } else if (t > .13 && t < .68) {
      final crest = _Waterline.crest(w, height, cut, t);
      final alpha = math.sin(math.pi * _beat(t, .13, .68));
      final random = math.Random(948);
      final edge = crest.computeMetrics().first;
      for (var i = 0; i < 4; i++) {
        c.drawPath(crest.shift(Offset(0, i * 6)), pen(foam, (.72 - i * .16) * alpha, 6 - i * 1.25));
      }
      for (var i = 0; i < 147; i++) {
        final q = edge.getTangentForOffset(edge.length * random.nextDouble())!.position;
        final r = random.nextDouble();
        final point = q + Offset(0, (i % 3 == 0 ? 180 : 34) * r - 13);
        c.drawCircle(point, (1 - r) * 5, pen(foam, alpha * .7, 1));
        c.drawCircle(point, (1 - r) * 4, fill(foam.withValues(alpha: alpha * .42)));
      }
    }
  }

  // 同一条曲线在鱼群、螺旋潮沟和黄铜光圈之间连续插值。
  void _current(Ornament a, Ornament b, double t) {
    double share(Ornament scene) => a == scene
        ? 1 - t
        : b == scene
        ? t
        : 0;
    final port = share(Ornament.settings), sand = share(Ornament.footprints);
    final fish = share(Ornament.library);
    if (port + sand + fish == 0) return;
    Offset point(Ornament page, double u) {
      return switch (page) {
        Ornament.settings => Offset(x, -74) + Offset.fromDirection(-math.pi + u * 2 * math.pi, 160),
        Ornament.library => Offset(x - 161 + 328 * u, -105 - 126 * math.sin(u * math.pi)),
        Ornament.footprints =>
          Offset(x + 39, -112) +
              Offset.fromDirection(u * math.pi * 2.72 + 2.63, 12 + 106 * u) +
              Offset((w - x) * math.pow(u, 8), -32 * math.pow(u, 6).toDouble()),
        _ => Offset(x - 170 + 340 * u, -85 + 17 * math.sin(u * 9)),
      };
    }

    Offset sample(double u) {
      if (t == 0) return point(a, u);
      if (t == 1) return point(b, u);
      return Offset.lerp(point(a, u), point(b, u), t)!;
    }

    if (sand + port > 0) {
      final water = sea(0xff529fa4, 0xff49a5ac);
      final edge = Color.lerp(water, brass, port)!;
      final curve = Path(), right = <Offset>[];
      final wake = Path(), lace = Path();
      for (int i = 0; i <= 136; i++) {
        final u = i / 136;
        final center = sample(u);
        final normal = Offset.fromDirection((sample(u + .002) - center).direction + math.pi / 2);
        final width = port * 7 + sand * (3 + 25 * u + 2 * math.sin(35 * u));
        final rim = center + normal * width;
        final lip = center - normal * (width * .86 + sand * (2 * math.sin(i * .8) + math.sin(i * 2)));
        if (i == 0) {
          curve.moveTo(rim.dx, rim.dy);
        } else {
          curve.lineTo(rim.dx, rim.dy);
        }
        right.add(lip);
        if (sand > 0) {
          final q = lip + normal * (5 + 4 * math.sin(i * .24));
          if (i % 17 < 4) {
            lace.moveTo(lip.dx, lip.dy);
            wake.moveTo(q.dx, q.dy);
          } else {
            lace.lineTo(lip.dx, lip.dy);
            wake.lineTo(q.dx, q.dy);
          }
        }
      }
      for (final v in right.reversed) {
        curve.lineTo(v.dx, v.dy);
      }
      curve.close();
      final alpha = .36 * sand + port;
      if (sand > 0) {
        c.drawPath(curve, pen(water, .09 * sand, 16));
        c.drawPath(curve, pen(water, .11 * sand, 8));
      }
      c.drawPath(
        curve,
        wash(-200, 12, [
          edge.withValues(alpha: .36 * alpha),
          Color.lerp(edge, foam, .46)!.withValues(alpha: .68 * alpha),
          edge.withValues(alpha: .91 * alpha),
        ]),
      );
      if (port > 0) c.drawPath(curve, pen(foam, port * .76, 1.18));
      if (sand > 0) {
        c.drawPath(lace, pen(foam, .37 * sand, 4));
        c.drawPath(lace, pen(foam, .92 * sand, 1.4));
        c.drawPath(wake, pen(foam, .68 * sand, .95));
      }
    }
    final step = fish == 0 && sand == 0 ? 7 : 1;
    for (int i = 0; i < 55; i += step) {
      final u = i / 56;
      final center = sample(u);
      final d = sample(u + .005) - center;
      at(center, 1, () {
        if (fish > 0) {
          for (int j = -1; j <= 1; j++) {
            art._fish(
              c,
              Offset(0, (j * 13 + 6 * math.sin(i * 2.3)) * fish),
              .24 + .12 * math.cos(i),
              j == 0 ? foam : art._blue,
              fish * .84,
            );
          }
        }
        if (sand > 0) {
          for (int j = 0; j < 8; j++) {
            final p = Offset(8 * math.cos(j + i), (math.sin(i * 3.75 + j * .31) - .66) * (3 + 14 * u));
            c.drawCircle(p, 1 + .67 * math.sin(j * 4 + i), fill(foam.withValues(alpha: sand * .65)));
          }
        }
        if (port > 0 && i % 7 == 0) {
          final blade = Path()
            ..moveTo(-2, 0)
            ..quadraticBezierTo(67, -3, 116, 46)
            ..lineTo(112, 83 * port)
            ..quadraticBezierTo(49, 69 * port, -2, 0);
          c.drawPath(blade, pen(navy, port * .93, 5));
          c.drawPath(blade, wash(0, 55, [brass.withValues(alpha: port), navy.withValues(alpha: port)]));
          c.drawPath(blade, pen(brass, port, 1.2));
          c.drawLine(const Offset(24, 10), Offset(103, 64 * port), pen(foam, .54 * port, .96));
          c.drawCircle(const Offset(41, 17), 4, fill(brass.withValues(alpha: port)));
        }
      }, angle: d.direction);
    }
  }

  void _breach(double t, {bool sprayOnly = false}) {
    if (t >= 1) return;
    final wave = math.sin(math.pi * t);
    final base = fluke + Offset(-25 - 32 * t, -40 - 29 * wave + 167 * t * t);
    c.save();
    c.clipRect(Rect.fromLTRB(0, -320, w, fluke.dy + 4));
    if (!sprayOnly) {
      at(base, .86 + wave * .1, () {
        _whale(wave);
      }, angle: -.84 + 1.42 * t);
    }
    c.restore();
    final random = math.Random(31);
    for (var i = 0; i < 99; i++) {
      final f = random.nextDouble() * 2 - 1;
      final dy = (1 - f.abs()) * random.nextDouble() * (13 + 88 * wave);
      final point = fluke + Offset(f * (57 + wave * 65) - 32 * t, 5 - dy);
      c.drawCircle(point, (1 - t) * random.nextDouble() * 2.4, fill(foam.withValues(alpha: .86)));
    }
    for (var i = 0; i < 3; i++) {
      c.drawArc(
        Rect.fromCenter(center: fluke, width: 104 + i * 27 + 65 * wave, height: 10 + i * 6),
        .03,
        3.05,
        false,
        pen(foam, (1 - t) * .83, 1.2),
      );
    }
  }

  void _pod(double port, double dive, {bool lead = true, bool whale = true, double approach = 0}) {
    if (dive >= 1) return;
    final wave = math.sin(dive * math.pi);
    final center = Offset(
      x + 14 - 28 * port - 138 * dive + 61 * approach,
      -115 + 23 * port - 24 * approach + 266 * dive - 26 * wave,
    );
    final scale = (1.10 - port * .78) * math.min(1.2, w / 390) + approach * .34 + wave * .18;
    if (whale) at(center, scale, () => _whale(wave + approach), angle: -.19 + .56 * dive + .15 * port);
    final p = 1 - dive;
    if (lead) {
      _jelly(
        Offset.lerp(medusa, Offset(x + 71, -96), port)! + Offset(33 * wave, -15 * approach),
        p * (1.03 - .23 * port),
        wave + approach,
      );
    }
    _jelly(Offset(x + 144 - port * 53, -239 + port * 46), .58 * p, wave);
    _jelly(Offset(x - 130 + port * 52, -164 - port * 42), .65 * p, wave);
  }

  void _whale(double stroke) {
    final lift = -24 * stroke;
    const rim = Color(0xff9ce3ee);
    final back = sea(0xff205580, 0xff2d5e89);
    final belly = sea(0xffb6e5ec, 0xff80b5d3);
    final body = Path()
      ..moveTo(-101, 6 + lift)
      ..quadraticBezierTo(-83, 3 + lift, -71, -8 + lift * .58)
      ..relativeLineTo(-3, -8)
      ..relativeLineTo(12, 4)
      ..cubicTo(-25, -25, 16, -53, 84, -35)
      ..cubicTo(114, -27, 132, -11, 113, 9)
      ..cubicTo(72, 60, 2, 37, -44, 23)
      ..quadraticBezierTo(-82, 14 + lift, -101, 13 + lift);
    c.drawPath(body, wash(-40, 40, [const Color(0xff5695b6), back, navy]));
    c.drawPath(body, pen(rim, .84, .86));
    c.save();
    c.clipPath(body);
    final random = math.Random(42);
    for (var i = 0; i < 136; i++) {
      final dx = random.nextDouble() * 210 - 98;
      c.drawOval(
        Rect.fromCenter(
          center: Offset(
            dx,
            -32 + random.nextDouble() * 23 + math.pow((dx - 55) / 28, 2).toDouble() + (dx < 0 ? lift * (-dx / 100) : 0),
          ),
          width: random.nextDouble() * 5,
          height: 1.6,
        ),
        fill(rim.withAlpha(84)),
      );
    }
    final throat = Path()
      ..moveTo(-78, 13 + lift)
      ..cubicTo(-3, 17, 48, 45, 126, -9)
      ..lineTo(124, 65)
      ..lineTo(-90, 50);
    c.drawPath(throat, wash(6, 42, [back, belly]));
    c.clipPath(throat);
    for (var i = 0; i < 7; i++) {
      c.drawPath(
        Path()
          ..moveTo(123, 1 + i * 3.6)
          ..quadraticBezierTo(67, 51 + i * 2, -29, 21),
        pen(back, .68, .73),
      );
    }
    c.restore();
    at(Offset(-98, 9 + lift), 1.2, () {
      c.drawPath(
        Path()
          ..moveTo(4, -3)
          ..cubicTo(-20, 0, -12, -21, -53, -30)
          ..quadraticBezierTo(-45, -7, -26, 1)
          ..quadraticBezierTo(-49, 12, -54, 25)
          ..cubicTo(-21, 28, -19, 5, 4, 4),
        wash(-26, 24, [back, navy, back]),
      );
      c.drawPath(
        Path()
          ..moveTo(-53, -30)
          ..quadraticBezierTo(-45, -7, -26, 1)
          ..quadraticBezierTo(-49, 12, -54, 25),
        pen(rim, .82, .82),
      );
    }, angle: -.09 + .39 * stroke);
    at(const Offset(26, 15), 1, () {
      c.drawPath(
        Path()
          ..moveTo(0, 0)
          ..cubicTo(-19, 8, -46, 24, -64, 51)
          ..quadraticBezierTo(-27, 48, 5, 9),
        wash(0, 54, [back, navy, back]),
      );
      c.drawPath(
        Path()
          ..moveTo(0, 0)
          ..quadraticBezierTo(-45, 19, -64, 51)
          ..quadraticBezierTo(-25, 48, 5, 9),
        pen(rim, .72, .85),
      );
    }, angle: -.14 - .46 * stroke);
    c.drawPath(
      Path()
        ..moveTo(65, 8)
        ..quadraticBezierTo(95, 6, 120, -7),
      pen(navy, .95, 1.5),
    );
    c.drawCircle(const Offset(60, 7), 3.1, fill(const Color(0xff081e33)));
    c.drawCircle(const Offset(61, 6), 1, fill(foam));
  }

  void _jelly(Offset point, double k, double pulse) {
    at(point, k, () {
      final edge = art.scene == _Scene.mark && !art.dark ? art._blue : foam;
      art._glow(c, Offset.zero, 48, foam.withAlpha(88));
      for (var i = 0; i < 8; i++) {
        c.drawPath(
          Path()
            ..moveTo(i * 3 - 10, 1)
            ..relativeCubicTo(-9 * pulse, 14, 12, 17 + 3 * pulse, i.isEven ? -4 : 5, 32 + i % 4 * 5),
          pen(i.isEven ? edge : const Color(0xffffeed2), .78, i.isEven ? .83 : 1.8),
        );
      }
      c.scale(1 - .2 * pulse, 1 + .18 * pulse);
      final bell = Path()
        ..moveTo(-17, 2)
        ..cubicTo(-17, -22, 16, -25, 17, 2)
        ..quadraticBezierTo(9, 10, 0, 4)
        ..quadraticBezierTo(-7, 11, -17, 2);
      c.drawPath(bell, wash(-16, 6, [const Color(0xeeffffff), const Color(0x888cffe7), foam]));
      c.drawPath(bell, pen(edge, .93));
      for (var j = -1; j <= 1; j++) {
        c.drawPath(
          Path()
            ..moveTo(0, -15)
            ..quadraticBezierTo(j * 14, -10, j * 10, 3),
          pen(foam, .73, .8),
        );
      }
    }, angle: .18 + pulse * .23);
  }

  static final _shellCurve = Path()
    ..addPolygon([
      Offset.zero,
      for (var i = 1; i <= 102; i++) Offset.fromDirection(i * .135, .039 * math.pow(i, 1.36).toDouble()),
    ], false);

  void _spiral(Offset point, double k, double p) {
    at(point, k, () {
      final golden = Color.lerp(art._coral, brass, p)!;
      if (p < 1) {
        final lip = Path()
          ..moveTo(-14, -10)
          ..cubicTo(-30, 2, -15, 19, -27, 25)
          ..quadraticBezierTo(16, 29, 20, 4);
        c.drawPath(lip, fill(golden.withValues(alpha: 1 - p)));
        for (var i = 0; i < 6; i++) {
          c.drawLine(Offset(-18 + i * 4, 14), Offset(-23 + i * 5, 24 - i * .38), pen(foam, 1 - p, 1.2));
        }
      }
      c.drawCircle(Offset.zero, 22 + 10 * p, fill(golden));
      c.drawCircle(Offset.zero, 20 + 8 * p, fill(Color.lerp(sea(0xffffe3ba, 0xffc6b292), navy, p)!));
      if (p > 0) {
        for (var i = 1; i <= 48; i++) {
          final dir = i * math.pi / 24;
          c.drawLine(Offset.fromDirection(dir, i % 6 == 0 ? 18 : 21), Offset.fromDirection(dir, 25), pen(brass, p, 1.4));
        }
      }
      if (p < 1) c.drawPath(_shellCurve, pen(art._coral, 1 - p, 2.2));
      at(Offset.zero, p, () {
        c.drawPath(
          Path()
            ..moveTo(0, -21)
            ..lineTo(5, 0)
            ..lineTo(0, 21)
            ..lineTo(-5, 0)
            ..close(),
          fill(foam),
        );
        c.drawPath(
          Path()
            ..moveTo(0, -21)
            ..lineTo(5, 0)
            ..lineTo(-5, 0),
          fill(art._coral),
        );
        c.drawCircle(Offset.zero, 3, fill(brass));
      }, angle: .58 + math.sin(p * math.pi * 3) * (1 - p));
    }, angle: (1 - p) * -2 * math.pi);
  }
}
