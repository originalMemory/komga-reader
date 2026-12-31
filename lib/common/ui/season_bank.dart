part of 'landscape.dart';

extension _Bank on _Pond {
  // 两季共有的动作沿时间正向播放，落叶和水滴始终向下。
  void crossing(PondSeason from, PondSeason to, double t) {
    final pair = from.index < to.index ? (from, to) : (to, from);
    final wind = math.Random(55);
    void splash(double x, double y, double start, double size) {
      final f = _beat(t, start, math.min(1, start + .48));
      if (f > 0 && f < 1) ring(x, y, size * f, math.sin(math.pi * f) * .85);
    }

    switch (pair) {
      case (PondSeason.spring, PondSeason.summer):
        for (int i = 0; i < 17; i++) {
          final f = _beat(t, i * .018, .45 + i * .018);
          final x = w * (.06 + .49 * wind.nextDouble() + f * .34);
          final y = h - 180 + wind.nextDouble() * 66;
          if (f > 0 && f < 1) {
            at(x, y - 227 * (1 - f) - 54 * math.sin(f * math.pi), i + f * 6, math.sin(f * math.pi), () {
              oval(0, 0, 10, 4, grad(-4, 4, [0xffffedde, 0xffd8576a]));
            });
          }
          if (i % 3 == 0) splash(x, y, .39 + i * .018, 54);
        }
      case (PondSeason.summer, PondSeason.autumn):
        // 荷塘的碎光聚向月影。
        for (int i = 0; i < 78; i++) {
          final f = _beat(to == PondSeason.autumn ? t : 1 - t, i * .004, .63 + i * .004);
          final x =
              w * (.4 + (wind.nextDouble() - .5) * (1 - f)) + 46 * math.sin(math.pi * f) * math.sin(math.pi * f * 2 + i);
          final y = ui.lerpDouble(h - 87 - wind.nextDouble() * 99, h * .385, f)!;
          final k = math.sin(f * math.pi);
          if (k > .01) {
            light(x, y, 11 * k, 0x9fffe392);
            oval(x, y, k * (6 - 4 * f), 1.4 * k, fill(0xffffecad));
          }
        }
        splash(w * .4, h - 132, .26, 122);
      case (PondSeason.summer, PondSeason.winter):
        // 冰缘上方先起薄雾，水珠凝成雪。
        final freeze = to == PondSeason.winter ? t : 1 - t;
        for (int i = 0; i < 72; i++) {
          final f = _beat(freeze, wind.nextDouble() * .38, .62 + wind.nextDouble() * .38);
          final x = w * wind.nextDouble() + math.sin(i + f * 4) * 25;
          final y = h - 140 - (1 - f) * (170 + wind.nextDouble() * 340);
          final k = math.sin(f * math.pi);
          if (k > .01) {
            light(x, y, 10 * k, 0x90c2edff);
            oval(x, y, 2.3 * k, 2.3 * k, fill(0xebffffff));
          }
        }
        for (int i = 0; i < 5; i++) {
          splash(w * (.11 + i * .19), h - 141 + math.sin(i * 5) * 23, .06 + i * .09, 53);
        }
      case (PondSeason.spring, PondSeason.winter):
        for (int i = 0; i < 13; i++) {
          final x = 22 + wind.nextDouble() * 287, y = h - 98 - wind.nextDouble() * 43;
          final f = _beat(t, .025 * i, .47 + .025 * i);
          if (f > 0 && f < 1) {
            final dy = ui.lerpDouble(h - 344 + x * .54, y, f * f)!;
            oval(x, dy, 3, 3 + (to == PondSeason.spring ? 6 * f : 0), fill(0xeaffffff));
            light(x, dy, 12, 0xaac5efff);
          }
          splash(x, y, .43 + .025 * i, 74);
        }
      case (PondSeason.spring, PondSeason.autumn):
      case (PondSeason.autumn, PondSeason.winter):
        final snow = pair.$2 == PondSeason.winter;
        for (int i = 0; i < (snow ? 90 : 40); i++) {
          final x = wind.nextDouble(), y = wind.nextDouble();
          final f = _beat(t, x * .28, .68 + x * .28);
          if (f == 0 || f == 1) continue;
          final turn = f * math.pi * 1.75 + i * .47;
          final px = snow ? w * (x + .53 * f - .18) + 22 * math.sin(turn) : w * (.5 + (.15 + .33 * y) * math.cos(turn));
          final py = snow
              ? h * y - 110 + f * 355
              : h * .57 + math.sin(turn) * (128 + y * 75) + 92 * (f - .5) * (to == PondSeason.autumn ? 1 : -1);
          final autumn = to == PondSeason.autumn ? f : 1 - f;
          at(px, py, turn, math.sin(f * math.pi) * (.51 + x * .65), () {
            c.scale(1, math.min(1.0, (autumn - y).abs() * 10 + .02));
            if (autumn > y) {
              leaf(-13, 0, 0, 26, 5, 0xffaf4120, 0xffffc34f);
            } else if (snow) {
              c.drawCircle(Offset.zero, 3, fill(0xedffffff));
            } else {
              oval(0, 0, 8, 5, grad(-5, 5, [0xffffefde, 0xffeb7485]));
            }
          });
        }
      default:
        break;
    }
  }

  // 分段收尖，枝干上沿留受光或积雪。
  void branch(Path path, double width, {double frost = 0}) {
    for (final curve in path.computeMetrics()) {
      final upper = Path(), lower = <Offset>[];
      final caps = <Offset>[];
      for (double d = 0; d < curve.length + 3; d += 3) {
        final tangent = curve.getTangentForOffset(math.min(d, curve.length))!;
        final k = width * (1 - math.min(d / curve.length, 1.0)) + 1;
        final normal = Offset.fromDirection(-tangent.angle + math.pi / 2, k * (.45 + r() * .1));
        final p = tangent.position + normal;
        if (d == 0) {
          upper.moveTo(p.dx, p.dy);
        } else {
          upper.lineTo(p.dx, p.dy);
        }
        lower.add(tangent.position - normal);
        if (frost > 0 && k > 3 && tangent.vector.dx.abs() > .44) {
          caps.add(tangent.position - Offset(0, k * .47));
        }
      }
      final bark = Path.from(upper);
      for (final p in lower.reversed) {
        bark.lineTo(p.dx, p.dy);
      }
      bark.close();
      c.drawPath(bark, fill(_mix(0xff78401f, 0xff493b37, frost)));
      c.drawPath(upper, line(_mix(0xffce8846, 0xff958274, frost), 1.3));
      c.drawPath(curve.extractPath(0, curve.length), line(0x65532923, 1.5));
      for (int i = 0; i < lower.length - 2; i += 3) {
        c.drawLine(lower[i], lower[i + 2], line(0x81604838, .8));
      }
      for (final p in caps) {
        oval(p.dx, p.dy, (4 + r() * 3) * frost, (2 + r() * 3) * frost, fill(dark ? 0xffb9d5e5 : 0xfff9fdff));
      }
    }
  }

  void persimmon() {
    final body = Path()
      ..moveTo(0, -13)
      ..cubicTo(34, -29, 35, 17, 6, 20)
      ..cubicTo(-31, 26, -35, -24, 0, -13);
    c.drawPath(
      body,
      Paint()
        ..shader = ui.Gradient.radial(
          const Offset(-9, -8),
          34,
          const [Color(0xffffba49), Color(0xffe86a12), Color(0xff973411)],
          [0, .6, 1],
        ),
    );
    c.drawPath(body, line(0xff8d3c15, .8));
    for (int j = 0; j < 52; j++) {
      oval(r() * 31 - 16, r() * 24 - 9, .53, .6, fill(0x59ffeba1));
    }
    oval(-13, -6, 4, 2, fill(0x85fff2b1));
    for (int i = 0; i < 4; i++) {
      leaf(0, -14, i * .84 + .26, 12, 3.8, 0xff4d3618, 0xff916329);
    }
    c.drawLine(const Offset(0, -14), const Offset(2, -23), line(0xff654320, 3));
  }

  void autumn(double growth, double open) {
    final moon = Offset(w * .4, h * .385 + (h * .615 - 138) * (1 - growth));
    pivot(moon.dx, moon.dy, 0, growth, () {
      stamp('moon', Rect.fromCircle(center: moon, radius: 155), () {
        light(moon.dx, moon.dy, 154, dark ? 0x92ffc87e : 0xcaffdc85);
        c.drawCircle(moon, 59, grad(moon.dy - 59, moon.dy + 59, [0xfffff5d6, 0xffffce74, 0xffffefb9]));
        for (int i = 0; i < 185; i++) {
          final p = moon + Offset.fromDirection(r() * math.pi * 2, math.sqrt(r()) * 51);
          light(p.dx, p.dy, 3 + r() * 15, i % 2 == 0 ? 0x43fffbcd : 0x23d68d54);
        }
        c.drawCircle(moon, 59, line(0xcffffbe1, 1.5));
      });
    });
    for (int i = 0; i < 205; i++) {
      final y = r();
      oval(
        moon.dx + (r() - .5) * (60 + 110 * y),
        h - 141 + y * 142,
        growth * (1 + r() * 21),
        .4 + r() * 1.12,
        fill(i % 4 == 0 ? 0xccfff7be : 0x66ffb538),
      );
    }
    at(w, 0, 0, 1, () {
      sweep(0, 0, 350, -155, .18, growth, () {
        branch(
          Path()
            ..moveTo(5, 0)
            ..quadraticBezierTo(-39, 52, -113, 28)
            ..quadraticBezierTo(-177, 7, -261, 131)
            ..moveTo(-163, 39)
            ..quadraticBezierTo(-175, 77, -254, 63)
            ..moveTo(-26, 159)
            ..lineTo(-75, 218)
            ..lineTo(-69, 257)
            ..moveTo(-34, 274)
            ..quadraticBezierTo(-32, 278, -22, 304)
            ..moveTo(5, 92)
            ..cubicTo(-50, 166, -10, 277, -55, 325)
            ..lineTo(-39, 414),
          9,
        );
        for (final (x, y, a) in [
          (-247, 63, 3.36),
          (-211, 67, 1.53),
          (-76, 218, 2.4),
          (-70, 251, 1.22),
          (-83, 32, 2.1),
          (-112, 30, 3.42),
          (-168, 42, 1.35),
          (-215, 83, 2.78),
          (-26, 169, 2.45),
          (-30, 217, 1.7),
          (-49, 307, 2.31),
          (-42, 389, 1.14),
        ]) {
          at(x.toDouble(), y.toDouble(), a, x < -70 ? 1 : .66, () {
            leaf(0, 0, 0, 71, 18, 0xff9b3820, 0xffdda633);
            for (int j = 1; j < 7; j++) {
              for (final side in [-1, 1]) {
                c.drawLine(
                  Offset(8 * j.toDouble(), 0),
                  Offset(8 * j + 14, side * 13 * math.sin(math.pi * j / 7)),
                  line(0x88ffdb7d, .7),
                );
              }
            }
          });
        }
        for (final (x, y, k) in [(-43, 53, .98), (-94, 65, 1.12), (-24, 315, .58)]) {
          at(x.toDouble(), y.toDouble(), -.18, k * (.3 + .7 * open), persimmon);
        }
      });
    });
    sweep(0, h - 140, -280, 125, .23, growth, () {
      stamp('reeds', Rect.fromLTWH(-80, h - 540, 240, 450), () {
        for (int j = 0; j < 11; j++) {
          final top = h - 330 - r() * 168;
          final x = 26 + r() * 103;
          final path = Path()
            ..moveTo(-9, h - 104)
            ..quadraticBezierTo(x * .19, top - 48, x, top);
          c.drawPath(path, line(0xbb87522b, 1.15));
          final curve = path.computeMetrics().first;
          for (int i = 0; i < 76; i++) {
            final a = curve.getTangentForOffset(curve.length - i * .92)!;
            final length = 3 + r() * 18;
            c.drawLine(
              a.position,
              a.position + Offset.fromDirection(-a.angle + (i.isEven ? .56 : -.7), length),
              line(0xbfffe7ac, .83),
            );
          }
        }
        for (final (x, y, k) in [(6, 274, 1.1), (77, 219, .76), (32, 191, 1.0), (105, 154, .5)]) {
          at(x.toDouble(), h - y, 0, k, () {
            for (int i = 0; i < 9; i++) {
              leaf(0, 0, i * 2.4, 41 + r() * 28, 10, 0xff455531, 0xff9a7b29);
            }
            for (int i = 0; i < 61; i++) {
              at(0, 0, i * 2.4 + math.sin(i) * .19, (1 - i * .012) * (.92 + .14 * math.cos(i * 7)), () {
                final p = Path()
                  ..moveTo(0, 0)
                  ..cubicTo(3, -27, -21, -31, -11, -40)
                  ..cubicTo(1, -47, -2, -16, 0, 0);
                c.drawPath(p, grad(-41, 0, [0xffffed9d, 0xfff1a31d, 0xffa5480d]));
                c.drawPath(p, line(0xffb76c18, .68));
              });
            }
          });
        }
      });
    });
    for (int i = 0; i < 14; i++) {
      leaf(r() * w, h - 145 + r() * 146, r() * .35, growth * (12 + r() * 25), 2 * growth, 0xffab4418, 0xffffb934);
    }
  }

  // 两季共用栖枝，脚下的分叉点和雀鸟走同一条轨迹。
  void perch(double winter) {
    rand = math.Random(37);
    final x = -100 - 36 * winter, y = h - 262 - 32 * winter;
    final limb = Path()
      ..moveTo(5 + 14 * winter, h - 284 - 143 * winter)
      ..cubicTo(-43, h - 281 - 142 * winter, x + 49, y - 10, x, y)
      ..quadraticBezierTo(x - 67 + 42 * winter, y + 16 - 13 * winter, -285 + 100 * winter, h - 189 - 102 * winter);
    branch(limb, 10 + 11 * winter, frost: _beat(winter, .29, .91));
    final leaves = 1 - _beat(winter, 0, .57);
    if (leaves > 0) {
      at(x - 42, y + 16, .49 * (1 - leaves), leaves, () {
        leaf(0, 0, 1.32, 63, 17, 0xff9b3816, 0xffdf8728);
        leaf(-33, 16, 2.32, 55, 14, 0xffbf5527, 0xfff3ad34);
      });
    }
  }

  void sparrow(double winter, double air, double flap) {
    final breast = _mix(0xffffd8a2, 0xfffaf8ee, winter);
    if (air < .45) {
      for (final x in [-18.0, -5.0]) {
        c.drawLine(Offset(x, -6), Offset(x + 4, 17), line(0xff392d23, 1.7));
        c.drawLine(Offset(x + 4, 17), Offset(x - 3, 18), line(0xff392d23, 1.4));
      }
    }
    for (int i = 0; i < 4; i++) {
      leaf(9, -9, .57 + i * .048, 54 - i * 2, 4, 0xff695b4c, 0xff302925);
    }
    oval(0, -7, 32, 21 + 3 * winter, grad(-28, 13, [0xff806753, breast, breast, 0xff998574]));
    oval(-20, -23, 20, 18, grad(-41, -7, [_mix(0xff835735, 0xffffffff, winter), breast, breast]));
    for (int j = 0; j < 96; j++) {
      final p = Offset.fromDirection(r() * 2 * math.pi, 18 * math.sqrt(r()));
      c.drawLine(Offset(-20, -23) + p, Offset(-17, -20) + p, line(0x58ffffff, .68));
    }
    c.drawPath(
      Path()
        ..moveTo(-38, -26)
        ..lineTo(-50, -23)
        ..lineTo(-37, -20),
      fill(0xff342620),
    );
    for (int i = 0; i < 68; i++) {
      final p = Offset.fromDirection(i * 2.4, 4 + math.sqrt(i) * 2);
      final pos = Offset(p.dx * 1.19, p.dy * .7 - 5);
      c.drawArc(
        Rect.fromCenter(center: pos, width: 6, height: 5),
        .62,
        1.78,
        false,
        line(i.isEven ? 0x80fff7de : 0x5081523a, .55),
      );
    }
    c.drawPath(
      Path()
        ..moveTo(-37, -14)
        ..quadraticBezierTo(-29, -4, -15, -12)
        ..quadraticBezierTo(-23, -6, -22, -4),
      fill(0x75432b24),
    );
    oval(-28, -27, 4, 4, fill(0xffd69c52));
    oval(-28, -27, 3.3, 3.3, fill(0xff201e1a));
    oval(-29, -28, 1, 1, fill(0xffffffff));
    at(-7, -16, air * (-1.02 + .96 * flap), 1 + air * .48, () {
      c.translate(7, 16);
      for (int i = 0; i < 7; i++) {
        leaf(-6, -14 - i * 1.1, .63 - i * .039, 45 + i * .84, 7, _mix(0xffbe8142, 0xffded6cb, winter), 0xff37312e);
      }
    });
  }

  // 两岸分别沿水纹封冻。轮廓固定，只有冰缘推进，细裂和反光随之露出。
  void ice(double growth, bool deepFreeze) {
    if (growth <= 0) return;
    final reach = growth * (.24 + (deepFreeze ? .38 : .08) * math.sin(math.pi * growth));
    for (final left in [true, false]) {
      at(left ? 0 : w, h - 152, 0, 1, () {
        if (!left) c.scale(-1, 1);
        final edge = Path()..moveTo(-4, 0);
        final frost = math.Random(left ? 337 : 912);
        final extent = w * reach * (left ? 1 : .83);
        for (int i = 1; i <= 54; i++) {
          final y = i * 3.0;
          final x =
              extent * (.58 + .19 * math.sin(y * .085 + (left ? 0 : 1)) + .13 * math.sin(y * .22) + .12 * frost.nextDouble());
          edge.lineTo(x * math.min(1, y / 18), y);
        }
        final sheet = Path.from(edge)
          ..lineTo(-4, 162)
          ..close();
        c.drawPath(sheet, grad(0, 162, dark ? [0x88234465, 0x966b9db9, 0xb0264668] : [0x86acd1e1, 0xc1eaf6fa, 0x9c99bfd8]));
        c.drawPath(edge, line(0xbde9fcff, 1.2));
        c.save();
        c.clipPath(sheet);
        for (int i = 0; i < 64; i++) {
          final x = frost.nextDouble() * extent, y = frost.nextDouble() * 156;
          oval(x, y, 2 + frost.nextDouble() * 22, .25 + frost.nextDouble() * .72, fill(i.isEven ? 0x93ffffff : 0x48467594));
          if (i % 8 == 0) {
            final crack = Path()
              ..moveTo(x, y)
              ..relativeLineTo(-21, 4)
              ..relativeLineTo(6, 3)
              ..relativeLineTo(-27, 8)
              ..moveTo(x - 21, y + 4)
              ..relativeLineTo(-24, -1);
            c.drawPath(crack, line(0xacfaffff, .81));
          }
        }
        c.restore();
        for (int i = 0; i < 14; i++) {
          final x = extent * (.6 + .52 * frost.nextDouble()), y = 10 + frost.nextDouble() * 139;
          oval(x, y, (3 + 11 * frost.nextDouble()) * growth, 1.9 * growth, fill(0xa1e1f6ff));
        }
      });
    }
  }

  void winter(double growth, double open, bool deepFreeze) {
    final snow = dark ? 0xffaac3d6 : 0xfff6fbff;
    for (int i = 0; i < 840; i++) {
      final y = r() * (h - 122) - 128 * (1 - growth);
      c.drawCircle(Offset(r() * w, y), growth * (.4 + math.pow(r(), 4) * 2.6), fill(i % 3 == 0 ? 0xdfffffff : 0x74ffffff));
    }
    ice(growth, deepFreeze);
    at(w, 0, 0, 1, () {
      c.save();
      c.translate(0, (1 - growth) * 257);
      // 石岸只沿右边缘升降，右侧留少量采样余量。
      stamp('rocks', Rect.fromLTWH(-224, h - 276, 232, 256), () {
        for (final (x, y, k) in [(-90, 147, 1.28), (-12, 164, 1.65), (-160, 112, .78), (-76, 94, 1.24), (-4, 73, 1.35)]) {
          at(x.toDouble(), h - y, -.13, k, () {
            final rock = Path()
              ..moveTo(-62, 7)
              ..lineTo(-52, -16)
              ..quadraticBezierTo(-31, -65, 23, -40)
              ..lineTo(58, -9)
              ..lineTo(62, 8)
              ..quadraticBezierTo(8, 22, -34, 9)
              ..close();
            c.drawPath(rock, grad(-40, 14, [0xff99acba, 0xff445363, 0xff243742]));
            for (int i = 0; i < 52; i++) {
              final p = Offset(-43 + r() * 80, -r() * 25);
              c.drawLine(p, p + Offset(-6, r() * 14), line(0x578ca5b9, 1 + r() * 2));
            }
            for (int i = 0; i < 12; i++) {
              oval(
                -44 + i * 8,
                -19 - 20 * math.sin(i * math.pi / 12),
                14,
                13 + r() * 7,
                grad(-54, -10, [snow, snow, 0xffa7b7cd]),
              );
            }
          });
        }
        for (int i = 0; i < 124; i++) {
          final x = r() * 197;
          oval(-x, h - 61 - x * .19 + r() * 28, 3 + r() * 14, .4 + r(), fill(i % 2 == 0 ? 0x83dae9f7 : 0x7630495a));
        }
      });
      c.restore();
      sweep(0, h - 427, 312, 28, -.27, growth, () {
        branch(
          Path()
            ..moveTo(-4, h - 412)
            ..lineTo(-48, 358)
            ..quadraticBezierTo(-33, 315, -49, 278)
            ..lineTo(-31, 227)
            ..quadraticBezierTo(-44, 118, -67, 41)
            ..lineTo(-175, 3)
            ..moveTo(-47, 278)
            ..quadraticBezierTo(-104, 189, -155, 219)
            ..lineTo(-193, 207)
            ..moveTo(-55, 92)
            ..lineTo(-118, 74)
            ..lineTo(-131, 51)
            ..moveTo(-35, 185)
            ..quadraticBezierTo(-89, 86, -173, 147)
            ..moveTo(-36, 180)
            ..lineTo(-49, 220)
            ..moveTo(-45, 358)
            ..quadraticBezierTo(-125, 328, -148, 249),
          19,
          frost: 1,
        );
        for (final (x, y, k) in [
          (-180, 211, .35),
          (-136, 214, .73),
          (-111, 217, .38),
          (-76, 242, .46),
          (-122, 66, .49),
          (-81, 79, .3),
          (-107, 22, .75),
          (-60, 62, .54),
          (-150, 135, .41),
          (-97, 126, 1.0),
          (-47, 212, .46),
          (-110, 307, .95),
          (-74, 344, .4),
          (-34, 381, .66),
        ]) {
          at(x.toDouble(), y.toDouble(), r() * math.pi, k * (.2 + .8 * open), plum);
        }
      });
    });
    sweep(0, h - 246, -124, 46, .22, growth, () {
      branch(
        Path()
          ..moveTo(-6, h - 246)
          ..quadraticBezierTo(52, h - 285, 60, h - 363),
        6,
        frost: 1,
      );
      at(51, h - 320, .2, .77, plum);
      at(60, h - 361, 1, .42, plum);
    });
    ring(91, h - 97, 50, .6 * growth);
    at(91, h - 100, .12, .6 * growth, () {
      c.scale(1, .47);
      plum();
    });
  }

  void plum() {
    stamp('plum', const Rect.fromLTWH(-30, -30, 60, 60), () {
      for (int j = 0; j < 5; j++) {
        at(0, 0, j * 1.257, .85 + .21 * math.cos(j * 4), () {
          oval(0, -11, 9, 11, grad(-22, 0, [0xffff8180, 0xffcf1426, 0xff870f20]));
          for (int i = -2; i <= 2; i++) {
            c.drawLine(Offset.zero, Offset(i * 3, -18), line(0x6eff9790, .72));
          }
          if (j.isEven) oval(-1, -20, 5, 2, fill(0xdaf8fbff));
        });
      }
    });
    for (int j = 0; j < 17; j++) {
      final p = Offset.fromDirection(j * 2.4, 4 + r() * 9);
      c.drawLine(Offset.zero, p, line(0xffffcb79, .72));
      c.drawCircle(p, 1, fill(0xffffecaf));
    }
  }
}
