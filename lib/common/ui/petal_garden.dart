part of 'landscape.dart';

extension _Garden on _Petal {
  void paint(Size size, {_Cut? cut, double t = 0}) {
    final k = art.homeScale(size);
    if (k <= 0) return;
    final w = size.width / k, inset = art.bottomInset / k;
    final x = w * (w > 610 ? .56 : .5);
    c.save();
    c.clipRect(Offset.zero & size);
    c.translate(0, size.height - art.bottomInset);
    c.scale(k);
    if (cut == null && art.layer != _HomeLayer.objects) _distance(w, x, inset);
    if (art.layer == null) _wind(w, x, cut, t);
    if (cut == null && art.layer != _HomeLayer.room) _flowers(w, x);
    c.restore();
  }

  void _distance(double w, double x, double inset) {
    final home = art.ornament == Ornament.home;
    final library = art.ornament == Ornament.library;
    final moon = art.ornament == Ornament.settings;
    final air = switch (art.ornament) {
      Ornament.home => tone(0xffeba287, 0xff885265),
      Ornament.library => tone(0xffaba2ce, 0xff62547e),
      Ornament.settings => tone(0xff90b8ab, 0xff456367),
      _ => tone(0xffedbf78, 0xff805039),
    };
    c.drawRect(Rect.fromLTRB(0, -316, w, inset), wash(-316, 20, [air.withAlpha(0), air.withAlpha(47), air.withAlpha(90)]));
    if (!home && !library && !moon) {
      final rng = math.Random(51);
      for (var i = 0; i < 84; i++) {
        final p = Offset(w * rng.nextDouble(), -rng.nextDouble() * 164);
        c.drawLine(p, p + Offset(4 + rng.nextDouble() * 19, -2), pen(stem, .075, .7));
      }
      return;
    }
    final sun = Offset(
      x +
          (home
              ? 82
              : library
              ? -75
              : -38),
      home ? -162 : -144,
    );
    art._glow(c, sun, 98, tone(0xffffdc9d, 0xffffc691).withAlpha(123));
    c.drawCircle(sun, 21, fill(art.dark ? const Color(0xffffe6ba) : const Color(0xfffff5e2), .89));
    final y = home ? -47.0 : -31.0;
    for (var j = 0; j < 3; j++) {
      final path = Path()..moveTo(0, y);
      for (var i = 0; i <= 12; i++) {
        final dx = w * i / 12;
        final height = 27 + 16 * math.cos(i + j) + 46 * (1 - j * .35) * math.pow(math.cos(i * .35 + j), 2);
        path.quadraticBezierTo(dx - w / 24, y - height - 23, dx, y - height);
      }
      path
        ..lineTo(w, y)
        ..close();
      c.drawPath(path, wash(y - 110, y, [green.withAlpha(48), air.withAlpha(12)]));
    }
    at(Offset(x + (home ? 137 : -12), y - 40), () {
      final ink = fill(stem, .36);
      bar(-17, -31, 34, 35, ink);
      c.drawPath(
        Path()
          ..moveTo(-30, -27)
          ..quadraticBezierTo(-12, -27, 0, -46)
          ..quadraticBezierTo(17, -25, 30, -27)
          ..quadraticBezierTo(0, -16, -30, -27),
        ink,
      );
      for (var i = -1; i <= 1; i++) {
        bar(i * 10 - 2, -19, 5, 11, fill(art.dark ? honey : paper, .82));
      }
      for (var i = 0; i < 20; i++) {
        final dx = (i - 11) * 4.0;
        oval(dx, 4 * math.sin(i), 13, 8, fill(green, .16));
        if (i % 3 == 0) blossom(Offset(dx, -5), 5, .45);
      }
    }, scale: home ? .79 : .58);
    if (home) {
      final lake = Rect.fromLTRB(0, y, w, inset);
      c.drawRect(lake, wash(y, 26, [green.withAlpha(30), tone(0xff7da2a3, 0xff75657d).withAlpha(95), air.withAlpha(26)]));
      final rng = math.Random(44);
      for (var i = 0; i < 115; i++) {
        final dx = rng.nextDouble() * w;
        oval(
          dx,
          y + rng.nextDouble() * (inset - y),
          2 + rng.nextDouble() * 15,
          .62,
          fill((dx - sun.dx).abs() < 35 ? paper : green, .34),
        );
      }
    } else if (library) {
      at(Offset(x - 153, -66), () {
        for (var i = 0; i < 3; i++) {
          final dx = i * 26.0;
          bar(dx - 24, -145, 3, 150, fill(stem, .48));
          for (var j = 0; j < 4; j++) {
            final dy = -140 + j * 38.0;
            c.drawPath(
              Path()
                ..moveTo(dx - 24, dy)
                ..relativeLineTo(14, 0)
                ..relativeLineTo(0, 17)
                ..relativeLineTo(12, 0)
                ..moveTo(dx - 24, dy + 10)
                ..relativeLineTo(7, 0)
                ..relativeLineTo(0, 15)
                ..relativeLineTo(19, 0),
              pen(stem, .34, 1.9),
            );
          }
        }
        bar(-32, -160, 5, 166, fill(stem, .6));
        bar(30, -160, 5, 166, fill(stem, .6));
      });
      c.drawRect(
        Rect.fromLTRB(0, -62, w, inset),
        wash(-62, 30, [stem.withAlpha(127), stem.withAlpha(67), stem.withAlpha(33)]),
      );
      for (var i = 0; i < 6; i++) {
        bar(0, -60 + i * 8, w, .68, fill(paper, .4));
      }
      for (int i = 0; i < 7; i++) {
        final y = -205 + 11 * math.sin(i * .87);
        raceme(Offset(x - 103 + i * 31, y), 47 + i % 3 * 12, .38);
        bar(x - 106 + i * 31, y, 2, 121, fill(stem, .24));
      }
      at(Offset(x + 53, -62), _lamp, scale: 1.24);
    } else {
      final center = Offset(x - 63, -114);
      final rim = Rect.fromCircle(center: center, radius: 136);

      c.save();
      c.clipPath(Path()..addOval(rim));
      for (var i = 0; i < 5; i++) {
        final dy = center.dy - 135 + i * 54;
        c.drawPath(
          Path()
            ..moveTo(center.dx - 140, dy)
            ..relativeLineTo(48, 0)
            ..relativeLineTo(0, 36)
            ..relativeLineTo(17, 0),
          pen(stem, .39, 3),
        );
      }
      bar(center.dx - 75, center.dy - 140, 3, 280, fill(stem, .46));
      c.restore();
    }
  }

  void _stoneBridge() {
    final arch = Path()
      ..moveTo(-147, 0)
      ..quadraticBezierTo(0, -139, 147, 0)
      ..lineTo(55, 0)
      ..cubicTo(40, -59, -40, -59, -55, 0)
      ..close();
    c.drawPath(arch, wash(-67, 0, [tone(0xffd3aba0, 0xff896777), tone(0xffa48987, 0xff61495e)]));
    c.drawPath(arch, pen(stem, .43, 1));
    for (int i = -6; i <= 6; i++) {
      final dx = i * 18.0, y = -68 + dx * dx * .0032;
      c.drawLine(Offset(dx, y), Offset(dx + 3, y + 8), pen(paper, .43, .95));
      c.drawLine(Offset(dx + 3, y + 8), Offset(dx + 16, y + 8 + dx * .095), pen(paper, .42, .91));
    }
    for (final dy in [0.0, 14.0, 18.0]) {
      c.drawPath(
        Path()
          ..moveTo(-147, -dy)
          ..quadraticBezierTo(0, -139 - dy, 147, -dy),
        pen(stem, .68, dy == 0 ? 4 : 1.85),
      );
    }
    for (var i = -6; i <= 6; i++) {
      final dx = i * 22.0, y = -69.5 * (1 - dx * dx / (147 * 147));
      bar(dx - 2, y - 23, 4, 24, fill(stem, .83));
      c.drawCircle(Offset(dx, y - 24), 3.3, fill(honey, .9));
    }
    for (final side in [-1, 1]) {
      at(Offset(121.0 * side, 0), () {
        if (flowers == null) {
          _bridgeFlowers();
        } else {
          flowers!.draw(this);
        }
      });
    }
    c.scale(1, -.52);
    c.drawPath(arch, fill(stem, .14));
  }

  void _bridgeFlowers() {
    for (var j = 0; j < 16; j++) {
      final dx = j * 5.0 - 37;
      oval(dx, -4 - 5 * math.cos(j), 9, 7, fill(green, .43));
      blossom(Offset(dx, -11 - j % 4 * 3), 4 + j % 3.0, .83);
    }
  }

  void _lamp() {
    final fire = Offset(0, -36);
    art._glow(c, fire, 74, honey.withAlpha(art.dark ? 195 : 72));
    final base = fill(stem, .92);
    oval(0, -3, 18, 4, base);
    bar(-9, -15, 18, 12, base);
    final glass = Path()
      ..moveTo(-8, -61)
      ..cubicTo(-1, -39, -29, -34, -10, -15)
      ..lineTo(10, -15)
      ..cubicTo(29, -34, 1, -39, 8, -61)
      ..close();
    c.drawPath(glass, wash(-60, -14, [paper.withAlpha(128), honey.withAlpha(120), paper.withAlpha(182)]));
    for (int j = -2; j <= 2; j++) {
      c.drawPath(
        Path()
          ..moveTo(j * 3, -59)
          ..quadraticBezierTo(j * 8, -32, j * 4, -14),
        pen(honey, .68, .83),
      );
    }
    c.drawPath(glass, pen(honey, .79));
    oval(0, -61, 8, 2, pen(paper, .8));
    if (art.dark) {
      c.drawPath(
        Path()
          ..moveTo(0, -43)
          ..quadraticBezierTo(-13, -20, 0, -21)
          ..quadraticBezierTo(9, -24, 0, -43),
        fill(const Color(0xffffe3a1)),
      );
    }
    bar(-14, -16, 28, 4, fill(honey));
  }

  void _flowers(double w, double x) {
    final edge = math.max(0.0, x - 237);
    final right = math.min(w, x + 254);
    if (edge > 0 && art.ornament == Ornament.home) {
      c.drawPath(
        Path()
          ..moveTo(-8, -43)
          ..quadraticBezierTo(edge * .76, -61, edge + 14, -145)
          ..moveTo(edge * .72, -80)
          ..quadraticBezierTo(edge * .86, -22, edge + 15, -37),
        pen(stem, .68, 5),
      );
      for (var i = 0; i < 7; i++) {
        final u = i / 7;
        blossom(Offset(edge * u, -43 - 95 * u * u), 10 + i % 3.0, .54);
      }
    }
    if (right < w && art.ornament != Ornament.home) {
      final y = switch (art.ornament) {
        Ornament.library => -217.0,
        Ornament.footprints => -193.0,
        _ => -150.0,
      };
      final extension = Path()
        ..moveTo(right - 8, y + 6)
        ..quadraticBezierTo(right + (w - right) * .34, y - 42, w, y - 13);
      c.drawPath(extension, pen(stem, .71, 3.2));
      final curve = extension.computeMetrics().first;
      for (double d = 24; d < curve.length; d += 43) {
        final point = curve.getTangentForOffset(d)!.position;
        leaf(point, 2.4 + .68 * math.cos(d), 32, .7);
        if (art.ornament == Ornament.library) raceme(point, 56 + 17 * math.sin(d), .69);
      }
    }
    switch (art.ornament) {
      case Ornament.home:
        final bloom = math.Random(74);
        for (int i = 0; i < 90; i++) {
          final u = bloom.nextDouble();
          final pos = Offset(edge + u * 124, -108 - u * 36 - bloom.nextDouble() * 51);
          blossom(pos, 3 + bloom.nextDouble() * 7, .28 + .47 * bloom.nextDouble());
        }
        at(Offset(edge - 6, -208), () => peach(.88), angle: -.07);
        at(Offset(edge - 25, -59), () => peach(.67), angle: -.42, scale: .63);
      case Ornament.library:
        at(Offset(right + 4, -237), () => vine(.9), scale: 1.17);
      case Ornament.footprints:
        at(Offset(right + 6, -193), () => sprigOfGold(.87), scale: .93, angle: .04);
        for (var i = 0; i < 20; i++) {
          final u = (i + .35 * math.sin(i * 2.4)) / 19;
          osmanthus(Offset(w * u, -16 - 13 * math.sin(u * 7) - 76 * u * u + 9 * math.cos(i * 4.6)), 3 + i % 4.0, .67);
        }
      case Ornament.settings:
        at(Offset(right + 5, -6), () => jadeBranch(.96), scale: 1.17);
      default:
        break;
    }
  }
}

extension _PetalPlaces on _Petal {
  void subpage(double w, double h) {
    final scene = art.ornament;
    final x = w * .51;
    if (scene.isDetail) {
      detail(w, h, scene == Ornament.series);
      return;
    }
    final bud = 1 - art.enter;
    final color = switch (scene) {
      Ornament.search || Ornament.login => art.rose,
      Ornament.history || Ornament.calendar => honey,
      Ornament.groups || Ornament.analysis => tone(0xffa784c4, 0xffbba3cb),
      _ => green,
    };
    art._glow(c, Offset(x, -16), 238, color.withAlpha(43));
    switch (scene) {
      case Ornament.login:
        at(const Offset(-5, -171), () => peach(.77), scale: .79 - .57 * bud, angle: .14 * art.sway);
        at(Offset(w * .61, -31 + 54 * art.approach), _stoneBridge, scale: .68);
        for (int i = 0; i < 16; i++) {
          final t = _beat(art.arrival, .025 * i, .58 + .025 * i);
          _drift(c, Offset(41 + i * 18 + 13 * math.sin(t * 6 + i), -175 + 153 * t + i % 4 * 5), .8, i + t * 3, art.rose);
        }
        _Pond(c, Size(w, h), art.dark, unit: 1).ring(w * .61, -19, 89 * art.enter, .67);
        c.drawRect(Rect.fromLTWH(0, -31, w, 31), fill(green, .11));
      case Ornament.search:
        at(const Offset(24, -43), () {
          for (int i = 0; i < 7; i++) {
            leaf(Offset.zero, i * .91, 77, .83);
          }
          for (int i = 0; i < 3; i++) {
            blossom(Offset(12 + i * 7, -10 - i * 6), 46 - i * 10, .86, tilt: i * .72);
          }
        }, scale: 1 - .68 * art.approach, angle: art.sway * .12);
        final f = art.enter;
        final pos = Offset(w * (.94 - .51 * f), -104 - 65 * math.sin(math.pi * f));
        for (int i = 0; i < 32; i++) {
          final u = i / 32;
          oval(pos.dx + u * 123, pos.dy + 34 * math.sin(6 * u + 2 * f), 1.3, 1, fill(honey, .62 * (1 - u)));
        }
        at(pos, () {
          for (final side in [-1, 1]) {
            c.save();
            c.scale(side * (.79 + .21 * math.cos(art.arrival * 30) * (1 - f)), 1);
            final wing = Path()
              ..cubicTo(14, -44, 37, -31, 23, -11)
              ..quadraticBezierTo(17, 4, 0, 0);
            c.drawPath(wing, fill(paper, .95));
            c.drawPath(wing, pen(honey, .63));
            for (int i = 1; i <= 4; i++) {
              c.drawLine(Offset.zero, Offset(i * 5, -16 - i.toDouble()), pen(honey, .34));
            }
            oval(10, 3, 9, 6, fill(paper, .86));
            c.restore();
          }
          oval(0, 0, 1.6, 11, fill(stem));
        }, angle: -.5 + art.sway);
      case Ornament.groups:
        at(Offset(w + 6, -176), () => vine(.76), scale: .95 - .55 * bud, angle: art.sway * .18);
        bar(0, -23, w, 23, fill(stem, .17));
        at(Offset(w * .64, -24 + 64 * art.approach), _lamp, scale: .93);
        at(Offset(w * .31, -26), () => _volume(.2 + .8 * art.enter), scale: .87);
      case Ornament.local:
        at(Offset(w - 28, -4), () => jadeBranch(.72), scale: .89 - .53 * bud);
        at(Offset(x - 68, -35), () => _volume(1 - art.approach), scale: .96);
        at(Offset(x - 32 + 46 * bud, -56 - 96 * bud), () => _marker(1, art.sway), angle: .56 + art.sway * .89, scale: .81);
      case Ornament.history:
        at(Offset(x - 61 - 95 * art.approach, -59), _letters, angle: -.14 + .4 * bud, scale: .9);
        for (int i = 0; i < 21; i++) {
          osmanthus(Offset(w * .37 + i * 8, -68 + 48 * math.sin(i * .35 + art.sway)), 3 + i % 4, .83);
        }
        at(Offset(w, -128), () => sprigOfGold(.82), scale: .84 - .5 * bud);
        at(Offset(x - 45, -68), () => _marker(art.enter, art.sway), scale: .78, angle: .25);
      case Ornament.calendar:
        final arc = Path()
          ..moveTo(0, -21)
          ..quadraticBezierTo(x, -147 + 114 * art.approach, w, -30);
        c.drawPath(arc, pen(green, .53, 1.4));
        final track = arc.computeMetrics().first;
        for (var i = 0; i < 7; i++) {
          final p = track.getTangentForOffset(track.length * (i + .6) / 7.2)!.position;
          final bloom = _beat(art.arrival, i * .086, .45 + i * .086);
          if (bloom == 0) continue;
          c.save();
          c.translate(p.dx, p.dy);
          c.scale(bloom);
          c.translate(-p.dx, -p.dy);
          leaf(p, -.82, 16, .74);
          if (i < 2) {
            oval(p.dx, p.dy, 4, 7, fill(art.rose, .72));
          } else if (i < 5) {
            blossom(p, 6 + i * 1.7, .83, tilt: .3 * i);
          } else {
            osmanthus(p, 10, .93);
          }
          c.restore();
        }
        at(Offset(w + 12, -3), () => jadeBranch(.56), scale: .56 - .35 * bud);
      case Ornament.analysis:
        for (int i = 0; i < 4; i++) {
          final dx = w - 44 - i * 56;
          bar(dx, -138, 4, 145, fill(stem, .26));
          bar(dx - 33, -143, 66, 6, fill(stem, .36));
          final bloom = _beat(art.arrival, .11 + i * .08, .69 + i * .08);
          if (bloom > 0) raceme(Offset(dx - 14, -135), (82 + 32 * math.sin(i * 3.7 + art.sway)) * bloom, .81);
        }
        at(Offset(w, -159), () => vine(.69), scale: .94 - .59 * art.approach, angle: art.sway * .19);
        at(
          const Offset(-8, -5),
          () {
            sprigOfGold(.72);
          },
          angle: math.pi,
          scale: .73,
        );
        c.drawPath(
          Path()
            ..moveTo(0, -17)
            ..quadraticBezierTo(w * .35, -72, x, -30)
            ..quadraticBezierTo(w * .7, 7, w, -61),
          pen(green, .46, 1.4),
        );
        for (var i = 0; i < 7; i++) {
          final p = Offset(x - 58 + i * 19, -35 + 15 * math.sin(i * .55 - .8));
          leaf(p, i.isOdd ? -.5 : 2.1, 18, .72);
          osmanthus(p, 5 + i % 3.0, .88);
        }
      default:
        break;
    }
  }
}
