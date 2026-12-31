part of 'landscape.dart';

extension _Seasons on _Scenery {
  void _seasonArt(Canvas canvas, Size size) {
    if (scene == _Scene.page) {
      _Pond(canvas, size, dark, unit: _placeScale(size)).placeBackground(ornament);
      return;
    }
    final p = _Pond(canvas, size, dark, unit: 1);
    final w = p.w, h = p.h;
    final winter = scene == _Scene.settings || ornament == Ornament.settings;
    final autumn = const [
      Ornament.layout,
      Ornament.history,
      Ornament.footprints,
      Ornament.calendar,
      Ornament.analysis,
      Ornament.week,
      Ornament.ranking,
    ].contains(ornament);
    final summer = const [
      Ornament.library,
      Ornament.local,
      Ornament.groups,
      Ornament.storage,
      Ornament.appearance,
      Ornament.windowBar,
    ].contains(ornament);
    switch (scene) {
      case _Scene.cover:
        final box = cover!;
        p.ring(box.center.dx, box.bottom, box.width * .76, .58);
        p.oval(box.center.dx, box.bottom + 3, box.width * .64, 4, Paint()..color = ink.withAlpha(43));
        p.at(box.right + 4, box.bottom - 7, -.45, .55, p.ginkgo);
      case _Scene.banner:
        if (ornament == Ornament.home) {
          final scale = math.min(w / 164, h / 93);
          p.light(w * .78, h * .52, h * .7, 0xcaffdf86);
          p.shore(w, h - 9, 11);
          p.at(w, h - 5, -.18, scale, () => p.twig(Ornament.home));
          p.at(w * .74, h * .30, .13, scale * .74, p.ginkgo);
          p.at(w * .37, h * .74, .18, scale * .57, () => p.swallow(.3));
        } else {
          p.moon(Offset(w - 76, h * .46), h * .29);
          p.at(w, h, 0, 1.08, () => p.twig(Ornament.footprints));
        }
      case _Scene.mark:
        final empty = ornament == Ornament.empty;
        p.at(w * .52, h * .53, .07, math.min(w / 90, h / 59), () {
          if (empty) {
            p.emptyPond();
          } else if (ornament == Ornament.menu || ornament == Ornament.detail) {
            p.ring(2, 12, 39, .9);
            p.at(15, 0, -.18, .8, () => p.fish(.24));
          } else if (const [Ornament.home, Ornament.bookmark, Ornament.info, Ornament.turn].contains(ornament)) {
            p.ring(-8, 18, 43, .93);
            p.at(0, -1, 0, .91, () => p.swallow(.4));
          } else if (winter) {
            p.plum();
          } else if (summer) {
            p.pad(-14, 16, .81);
            p.at(9, -7, -.27, .81, () => p.dragonfly(0));
          } else if (autumn) {
            p.at(-8, 9, -.36, .89, p.ginkgo);
            p.at(17, 9, .62, .55, p.maple);
          } else {
            p.blossom(1);
          }
        });
      case _Scene.navigation:
        p.shoreline(ornament);
      case _Scene.tab:
        p.tabSpray(ornament);
      case _Scene.sidebar:
        p.scroll();
      case _Scene.panel:
        p.panelEdge();
      case _Scene.caption:
        p.caption();
      case _Scene.button:
        p.buttonEdge();
      default:
        p.cardEdge(ornament, winter);
    }
  }
}

double _placeScale(Size size) => math.min(1.65, math.min(size.width / 390, size.height / 510));

class _Arrival extends CustomPainter {
  final Ornament kind;
  final bool dark;
  final double t;
  const _Arrival(this.kind, this.dark, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.clipRect(Offset.zero & size);
    _Pond(canvas, size, dark, unit: _placeScale(size)).arrival(kind, t);
  }

  @override
  bool shouldRepaint(_Arrival old) => old.t != t || old.kind != kind || old.dark != dark;
}

extension _PlacesOfYear on _Pond {
  void ginkgo() {
    final fan = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(-6, -14, -22, -19)
      ..quadraticBezierTo(-16, -32, -3, -31)
      ..lineTo(0, -24)
      ..lineTo(2, -32)
      ..quadraticBezierTo(14, -32, 23, -21)
      ..quadraticBezierTo(9, -13, 0, 0);
    c.drawPath(fan, grad(-32, 0, [0xffffde73, 0xffce802b]));
    c.drawPath(fan, line(0xffa16229, .7));
    for (int i = -6; i <= 6; i++) {
      c.drawLine(Offset.zero, Offset.fromDirection(-math.pi / 2 + i * .124, i == 0 ? 23 : 29), line(0x97ffed99, .62));
    }
    c.drawLine(Offset.zero, const Offset(-2, 10), line(0xff9a6a27, 1.2));
  }

  void twig(Ornament kind) {
    branch(
      Path()
        ..moveTo(4, -42)
        ..quadraticBezierTo(-21, -12, -64, -17)
        ..lineTo(-115, 2)
        ..moveTo(-36, -19)
        ..quadraticBezierTo(-44, -36, -80, -31),
      4,
    );
    for (final (x, y, k) in [(-24.0, -24.0, .74), (-56.0, -17.0, .53), (-73.0, -31.0, .38), (-92.0, -6.0, .29)]) {
      at(x, y, x * .09, k, () {
        switch (kind) {
          case Ornament.settings || Ornament.login:
            plum();
          case Ornament.footprints:
            c.rotate(-x * .09);
            persimmon();
          case Ornament.calendar || Ornament.series || Ornament.analysis:
            ginkgo();
          case Ornament.history:
            maple();
          case Ornament.library || Ornament.groups || Ornament.local:
            leaf(0, 0, .48, 35, 9, 0xff286253, 0xff97ab58);
            leaf(0, 0, -.48, 44, 6, 0xff345f44, 0xff6d8e47);
          default:
            blossom(1);
        }
      });
    }
  }

  void maple() {
    for (int i = -3; i <= 3; i++) {
      leaf(0, 0, -math.pi / 2 + i * .69, 33 - 5 * i.abs().toDouble(), 6, 0xff983b21, 0xffeb7731);
    }
    c.drawLine(Offset.zero, const Offset(0, 14), line(0xff92441e, 1.4));
  }

  void moon(Offset pos, double radius) {
    light(pos.dx, pos.dy, radius * 2.8, dark ? 0x88ffe6a0 : 0xaaffc763);
    c.drawCircle(pos, radius, grad(pos.dy - radius, pos.dy + radius, [0xffffedb5, 0xffffcc72, 0xfffff8cc]));
    for (int i = 0; i < 48; i++) {
      final q = pos + Offset.fromDirection(i * 2.4, r() * radius * .81);
      light(q.dx, q.dy, radius * .24, 0x11ad7432);
    }
  }

  void placeBackground(Ornament kind) {
    final winter = kind == Ornament.login || kind == Ornament.analysis;
    final autumn = [Ornament.series, Ornament.calendar, Ornament.history].contains(kind);
    final water = winter
        ? tone(0xff678398, 0xff537897)
        : autumn
        ? tone(0xffbc8748, 0xffbc834f)
        : tone(0xff659a87, 0xff67a099);
    c.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      grad(0, h, [
        water.withAlpha(44).toARGB32(),
        water.withAlpha(0).toARGB32(),
        water.withAlpha(12).toARGB32(),
        water.withAlpha(82).toARGB32(),
      ]),
    );
    final left = kind == Ornament.groups || kind == Ornament.calendar;
    c.saveLayer(Rect.fromLTWH(0, 0, w, 153), fill(kind.isDetail ? 0x66ffffff : 0x87ffffff));
    at(left ? 0 : w, 0, 0, 1, () {
      c.scale(left ? -1 : 1, -1);
      switch (kind) {
        case Ornament.search:
          at(0, 0, 0, .51, () {
            c.translate(-w, 0);
            c.scale(1, -1);
            willow();
          });
        case Ornament.groups:
          at(-102, -102, 0, .42, () {
            c.translate(95, 250);
            c.scale(1, -1);
            bamboo();
          });
        case Ornament.analysis:
          branch(
            Path()
              ..moveTo(8, -5)
              ..lineTo(-103, -61)
              ..lineTo(-141, -54),
            4,
          );
          for (int j = 0; j < 4; j++) {
            for (int i = 0; i < 25; i++) {
              final start = Offset(-33.0 - j * 27, -18.0 - j * 11);
              c.drawLine(start, start + Offset.fromDirection(i * .25, 12 + r() * 21), line(0xff3d7169, .85));
            }
          }
        default:
          at(0, kind.isDetail ? -57 : -76, 0, kind.isDetail ? 1.17 : 1.43, () {
            c.scale(1, -1);
            twig(kind);
          });
      }
    });
    c.restore();
    c.translate(0, h);
    c.drawRect(Rect.fromLTRB(0, -105, w, 0), grad(-105, 0, [water.withAlpha(0).toARGB32(), water.withAlpha(78).toARGB32()]));
    for (int i = 0; i < w * .85; i++) {
      oval(w * r(), -r() * 96, 2 + 27 * r(), .3 + r() * .7, fill(i.isOdd ? 0x48fff0bf : water.withAlpha(82).toARGB32()));
    }
  }

  void arrival(Ornament kind, double time) {
    c.translate(0, h);
    double beat(double start, double end) => _beat(time, start, end);
    final winter = kind == Ornament.login || kind == Ornament.analysis;
    final shore = 1 - beat(.08, .69);
    final settle = beat(.16, .92);
    final sway = math.sin(2 * math.pi * settle) * (1 - settle);
    if (winter) {
      for (int i = 0; i < 150; i++) {
        final k = r() * 1.9;
        oval(w * r() + sway * 12, -r() * h - (1 - settle) * (25 + 30 * k), k, k, fill(0x77ffffff));
      }
    }
    switch (kind) {
      case Ornament.detail:
        final land = beat(.19, .73), drop = beat(.34, .74), wave = beat(.68, 1);
        final bend = math.sin(math.pi * beat(.65, .94));
        ring(w * .29, -35, 95 * wave, .85 * wave);
        final x = w - 114;
        c.drawPath(
          Path()
            ..moveTo(w, 0)
            ..quadraticBezierTo(x, -202 + 9 * bend, x - 131, -40),
          line(0xff788442, 2.7),
        );
        for (int i = 0; i < 8; i++) {
          final u = w - 12 - i * 14;
          at(u, -4, -.47 + r() * .8 + sway * .11, .6 + r() * .58, smartweed);
        }
        final air = 1 - land;
        at(x - 2 + air * 192, -115 - air * 127 + 4 * bend, -.13 - .25 * air, .86, () => kingfisher(air, land));
        at(
          w * .29 - 58 * (1 - drop) + 22 * math.sin(drop * math.pi * 2),
          -38 - 127 * (1 - drop),
          -.22 - 3 * (1 - drop),
          .68 * math.min(1, drop * 6),
          () => petal(1.54, .67),
        );
      case Ornament.series || Ornament.analysis:
        final fall = kind == Ornament.series;
        final water = fall ? tone(0xffbc8748, 0xffbc834f) : tone(0xff678398, 0xff537897);
        if (fall) {
          moon(Offset(w * .77, -115 + 56 * shore), 16);
          reflections(w * .77, beat(.29, .97));
        }
        for (int j = 0; j < 4; j++) {
          final x = w * (j * .28 + .09), y = -93 + j * 13.0;
          for (int i = 0; i < 75; i++) {
            final dx = (r() - .5) * w * .37;
            oval(x + dx, y, r() * 19, (1 - dx.abs() / w * 4) * r() * 18, Paint()..color = water.withAlpha(19));
          }
        }
        final count = fall ? 3 : 5;
        for (int i = 0; i < count; i++) {
          final f = beat(.12 + (count - 1 - i) * .047, .81 + (count - 1 - i) * .042);
          final x = w * ((fall ? .32 : .15) + i * .52 / (count - 1));
          at(
            x * f - (1 - f) * (48 + (count - 1 - i) * 36),
            (fall ? -196 : -162) - i * 14 + 42 * (1 - f),
            -.09,
            (.77 - r() * .28) * (.62 + .38 * f),
            () => goose(i * 1.9 + 4 * math.pi * (f - 1)),
          );
        }
        at(fall ? 0 : w, 54 * shore, sway * .091, 1, () {
          if (!fall) c.scale(-1, 1);
          reeds(winter);
        });
      case Ornament.search:
        final fly = beat(.1, .82), wave = beat(.5, 1);
        ring(w * .66, -44, 103 * wave, .8 * wave);
        at(
          -56 + (w * .66 + 56) * fly,
          -81 - 96 * (1 - fly) + 32 * math.sin(math.pi * fly),
          .61 + .35 * math.sin(fly * math.pi * 2),
          1.21,
          () => swallow(.83 * math.cos(fly * math.pi * 6)),
        );
        for (int i = 0; i < 20; i++) {
          leaf(i * 4, 4 + 68 * shore, -2 + r(), 50 + r() * 84, 5, 0xff316554, 0xffbac266);
          oval(w * r(), -r() * 90, 5, 2, fill(0xeaf49b9c));
        }
      case Ornament.groups || Ornament.local:
        if (kind == Ornament.groups) {
          at(w, 90 * shore, 0, .87, () {
            c.translate(-w, 246 - h);
            lotus(.4 + .6 * beat(.05, .71));
          });
          for (int i = 0; i < 2; i++) {
            final f = beat(.14 + i * .12, .81 + i * .15), a = math.sin(f * math.pi);
            final x = w * (i == 0 ? .35 : .71);
            at(
              x - (1 - f) * (x + 44),
              -153 - 28 * i - 54 * a + 14 * math.sin(f * math.pi * 4),
              -.35 + .59 * i + .47 * a,
              i == 0 ? .73 : .54,
              () => dragonfly(.37 - .66 * i + a * math.sin(f * math.pi * 16)),
            );
          }
        } else {
          for (int i = 0; i < 2; i++) {
            final f = beat(.21 - i * .13, .96 - i * .17);
            at(
              -52 + (52 + w * (.23 + .25 * i)) * f,
              -56 + 32 * i - 18 * math.sin(f * math.pi),
              .22 - .07 * i - .26 * math.sin(f * math.pi * 2),
              1.12 - .21 * i,
              () => fish(.5 - .86 * i + math.sin(f * math.pi * 6) * .79),
            );
          }
          at(w, 76 * shore, sway * .09, .79, () {
            c.translate(-w, 246 - h);
            lotus(.24);
          });
        }
      case Ornament.history:
        at(0, 69 * shore, sway * .08, 1, () => reeds(false));
        for (int i = 0; i < 30; i++) {
          final t = i / 30;
          final x = w * (.61 + .22 * math.sin(t * 8) + .13 * r());
          // 近处几片随风落下，其余叶片已在水中漂流。
          final falling = i % 3 == 1;
          final f = falling ? beat(.06 + t * .43, .54 + t * .38) : 1.0;
          final drift = 1 - beat(t * .37, .8 + t * .2);
          if (falling && f > .95) {
            final wave = beat(.5 + t * .38, .62 + t * .38);
            if (wave < 1) ring(x - 43 * drift, -118 + 119 * t, 14 * wave, .52 * math.sin(wave * math.pi));
          }
          at(
            x - 43 * drift + math.sin(f * math.pi * 2 + i) * 22 * (1 - f),
            -118 + 119 * t - (1 - f) * (95 + i % 4 * 22),
            i - 2.7 * (1 - f),
            (.18 + .74 * t) * math.min(1, f * 5),
            () {
              c.scale(1, 1 - .52 * f);
              maple();
            },
          );
        }
      case Ornament.calendar:
        moon(Offset(w * .36, -107 - 46 * settle), 36);
        reflections(w * .36, beat(.25, 1));
        for (int i = 0; i < 8; i++) {
          final f = beat(.17 + i * .046, .71 + i * .04);
          final k = 3 * math.sin(math.pi * f);
          oval(w - 90 - 92 * f + 25 * math.sin(f * 6 + i), -115 - i * 3 + 118 * f, k, k * .68, fill(0xffffc950));
        }
        at(w, -8 + 63 * shore, .12 * sway, 1.38, () {
          twig(Ornament.groups);
          for (int i = 0; i < 56; i++) {
            final x = -32 - i % 4 * 23 + r() * 14, y = -15 - i % 3 * 24 + r() * 12;
            c.drawLine(Offset(x, y), const Offset(-17, -24), line(0x7061572d, .81));
            for (int j = 0; j < 4; j++) {
              oval(x + 2 * math.cos(j * 1.57), y + 2 * math.sin(j * 1.57), 2, 2, fill(j.isEven ? 0xffe6a11e : 0xffffd56b));
            }
          }
        });
      default:
        final first = beat(.1, .62), second = beat(.32, .86);
        final dip = 4 * math.sin(math.pi * beat(.55, .74)) + 5 * math.sin(math.pi * beat(.8, 1));
        branch(
          Path()
            ..moveTo(-4, -18)
            ..quadraticBezierTo(48, -127 + dip * 2, 193, -79),
          16,
          frost: 1,
        );
        at(69 - 128 * (1 - first), -109 - 91 * (1 - first) + dip, .06, .78, () {
          c.scale(-1, 1);
          sparrow(1, math.min(1, 5 * (1 - first)), math.sin(first * math.pi * 6));
        });
        at(
          131 + (w - 81) * (1 - second),
          -108 - 104 * (1 - second) + dip,
          -.16,
          .67,
          () => sparrow(1, math.min(1, 5 * (1 - second)), math.sin(second * math.pi * 6)),
        );
        for (int i = 0; i < 20; i++) {
          final dx = i * 6.0;
          oval(dx, -7 + dx * .16, 24, 22 + r() * 16, grad(-37, 6, [0xfff2f5ef, 0xff94abbd, 0xff465461]));
        }
        at(-64 * shore, -42, .1 * sway, 1.37, () {
          c.scale(-1, 1);
          twig(Ornament.login);
        });
        ring(w * .73, -33, 60, .65);
    }
  }

  void reflections(double x, double reveal) {
    for (int i = 0; i < 57; i++) {
      oval(x + (r() - .5) * 65, -r() * 92, (3 + r() * 15) * reveal, .5 + r(), fill(0x98ffe8a6));
    }
  }

  void reeds(bool snow) {
    for (int i = 0; i < 31; i++) {
      final x = r() * 144, y = -48 - r() * 126;
      final path = Path()
        ..moveTo(r() * 97, 0)
        ..quadraticBezierTo(x * .45, y - 25, x, y);
      c.drawPath(path, line(snow ? 0xff859192 : 0xffae753c, 1.2));
      for (int j = 0; j < 19; j++) {
        c.drawLine(
          Offset(x + j * 1.48, y + j * .44),
          Offset(x + j * 1.48 + 6, y + j * .52 - 4 + r() * 11),
          line(snow ? 0xcaf9ffff : 0xd5ffcd75, 1),
        );
      }
    }
  }

  void goose(double angle) {
    oval(0, 0, 21, 6, grad(-6, 6, [0xff51483e, 0xffd9c9b4]));
    c.drawLine(const Offset(10, -1), const Offset(34, -4), line(0xff51463c, 4));
    oval(34, -5, 5, 3, fill(0xff372f2a));
    c.drawLine(const Offset(37, -5), const Offset(43, -4), line(0xffdd8d26, 2));
    for (int i = 0; i < 8; i++) {
      leaf(5, -2, math.pi + math.cos(angle) * 1.2 + i * .079, 48 - i * 3, 5, 0xffaf9478, 0xff372f27);
    }
  }

  void smartweed() {
    final length = 46 + r() * 91;
    c.drawPath(Path()..quadraticBezierTo(-5, -length * .7, -25, -length), line(0xff71784f, 1.25));
    leaf(-6, -length * .45, -.39, 53, 6, 0xff486744, 0xffa0ac76);
    leaf(-7, -length * .47, -2.64, 65, 5, 0xff496b55, 0xffabb26c);
    for (int i = 0; i < 19; i++) {
      oval(-25 + i * .68 + r() * 4, -length + i * 1.48, 2.4, 3.2, fill(i.isEven ? 0xffcf6269 : 0xffffbdb0));
    }
  }

  void kingfisher(double air, double land) {
    for (final x in [-9.0, 3.0]) {
      c.drawLine(Offset(x, 7), Offset(x - 5, 18), line(0xffb7491c, 3));
    }
    leaf(12, -9, .97, 61, 7, 0xff144857, 0xff3b8291);
    oval(0, -12, 27, 29, grad(-40, 14, [0xff007992, 0xffe4812b, 0xffeabc76]));
    oval(-21, -35, 24, 19, grad(-54, -18, [0xff1995a4, 0xff154761, 0xfffca23a]));
    c.drawPath(
      Path()
        ..moveTo(-37, -35)
        ..lineTo(-86, -12)
        ..lineTo(-36, -27),
      fill(0xff322e27),
    );
    oval(-30, -34, 4, 4, fill(0xff172031));
    oval(-31, -35, 1.5, 1.5, fill(0xffffffff));
    leaf(-20, -27, -.51, 27, 5, 0xffffeed2, 0xfffcf4cb);
    final wing = math.min(1.0, air * 5);
    at(-5, -22, wing * (-1.1 + .95 * math.cos(land * math.pi * 6)), 1 + wing * .48, () {
      for (int i = 0; i < 10; i++) {
        leaf(0, -14 + i * 2, .74 + i * .046, 66 - i * 3, 7, 0xff299fb5, 0xff153d59);
      }
    });
    for (int i = 0; i < 94; i++) {
      final p = Offset.fromDirection(i * 2.4, r() * 16);
      oval(-20 + p.dx, -42 + p.dy * .53, 1.3, .78, fill(0xabc1f3e1));
      oval(9 + p.dx, -17 + p.dy, .86, 1.4, fill(0xa2b5dede));
    }
  }
}

/// 图书封面带起水纹，系列封面掠过银杏。详情互跳时加大两侧的展开距离。
class SeasonCoverFlight extends CustomPainter {
  final double t;
  final bool series, between;
  const SeasonCoverFlight(this.t, {required this.series, required this.between});
  @override
  void paint(Canvas canvas, Size size) {
    final lift = math.sin(math.pi * t);
    if (lift < .001) return;
    final p = _Pond(canvas, size, false, unit: size.width / 150);
    final spread = lift * (between ? 59 : 43);
    if (series) {
      // 系列展开为错落的册页，详情间封面同位时仍能看到翻开的过程。
      for (final i in [2, 1]) {
        final angle = lift * i * (between ? .105 : .072);
        p.at(6, p.h - 6, angle, 1, () {
          final page = RRect.fromRectAndRadius(Rect.fromLTWH(-6, 6 - p.h, 150, p.h), const Radius.circular(6));
          canvas.drawRRect(page, p.fill(i == 2 ? 0xff426557 : 0xffe2b571));
          canvas.drawRRect(page.deflate(3), p.line(0xffffebbb, .92));
        });
      }
    } else {
      p.ring(p.w / 2, p.h * .97, 78 + spread, .89 * lift);
    }
    for (int i = 0; i < 7; i++) {
      final side = i.isEven ? 1 : -1;
      final x = p.w / 2 + side * (p.w / 2 - 5 + spread * (.55 + .41 * math.sin(i * 3.3 + t * 2)));
      final y = p.h * (1.18 - i * .098 - t * .58);
      p.at(x, y, side * (i + t * 3), lift * (.33 + i % 3 * .11), () {
        if (series) {
          p.ginkgo();
        } else {
          p.petal(.51, 1);
        }
      });
    }
  }

  @override
  bool shouldRepaint(SeasonCoverFlight old) => old.t != t || old.series != series || old.between != between;
}
