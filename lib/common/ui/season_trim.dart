part of 'landscape.dart';

Color seasonTabColor(BuildContext context, Ornament page) {
  final dark = Theme.brightnessOf(context) == Brightness.dark;
  return switch (page) {
    Ornament.library => Color(dark ? 0xff195358 : 0xffb9e6de),
    Ornament.footprints => Color(dark ? 0xff70432b : 0xffffd69b),
    Ornament.settings => Color(dark ? 0xff354c6c : 0xffd1e4fb),
    _ => Color(dark ? 0xff415639 : 0xffdeedbf),
  };
}

extension _SeasonTrim on _Pond {
  // 一条水线延伸到玻璃边缘，波峰保持在文字下方。
  void shore(double width, double y, double depth) {
    final color = tone(0xff378c80, 0xff8edaca);
    for (int j = 0; j < 3; j++) {
      final level = y + j * depth * .22;
      final path = Path()
        ..moveTo(-2, level)
        ..cubicTo(width * .25, level - depth, width * .44, level + depth, width * .67, level - depth * .16)
        ..quadraticBezierTo(width * .84, level - depth * .63, width + 2, level);
      c.drawPath(path, line(j == 0 ? 0x9afff2c1 : color.withAlpha(110).toARGB32(), .82));
      path
        ..relativeLineTo(0, depth * 2)
        ..lineTo(-2, level + depth * 2)
        ..close();
      c.drawPath(path, Paint()..color = color.withAlpha(24));
    }
    for (int i = 0; i < 24; i++) {
      oval(w * r(), y + depth * (r() - .4), 1 + r() * 5, .55, fill(0xcaffefb4));
    }
  }

  void shoreline(Ornament page) {
    shore(w, h - 9, 9);
    if (page != Ornament.home) {
      at(0, h - 2, 0, .34, () {
        c.scale(-1, 1);
        twig(Ornament.groups);
      });
    }
    if (page != Ornament.settings) at(w, h - 1, 0, .35, () => twig(page));
    for (int i = 1; i < 4; i++) {
      final x = w * i / 4;
      oval(x, h - 14, 1.6, 1.6, fill(0xbcdfac55));
      oval(x + 4, h - 16, .95, .95, fill(0xbafff3cf));
    }
  }

  void pad(double x, double y, double k) {
    at(x, y, -.22, k, () {
      c.scale(1, .55);
      final pad = Path()
        ..moveTo(0, 0)
        ..arcTo(const Rect.fromLTWH(-20, -18, 40, 36), .96, 5.7, false)
        ..close();
      c.drawPath(pad, grad(-18, 17, [0xff89bb84, 0xff236962]));
      c.drawPath(pad, line(0xfff4d795, 1));
      for (int i = 0; i < 11; i++) {
        c.drawLine(Offset.zero, Offset.fromDirection(1 + i * .54, 16), line(0x91fce99d, .65));
      }
      oval(-6, -8, 3, 4, fill(0xcdf9ffff));
    });
  }

  void tabSpray(Ornament page) {
    final wide = w > 128;
    final k = wide ? 1.08 : math.min(1.0, (w - 32) / 53);
    if (k <= 0) return;
    if (wide) c.clipRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, w, h), const Radius.circular(14)));
    at(w, h * .5, 0, k, () {
      switch (page) {
        case Ornament.library:
          pad(-13, 5, .65);
          pad(-17, 13, .39);
          at(-14, -5, -.18, .34, () {
            for (int i = -2; i <= 2; i++) {
              petal(i * .57, 1 - i.abs() * .09);
            }
          });
        case Ornament.footprints:
          at(-15, 7, -.31, .48, ginkgo);
          at(-10, 10, .84, .38, maple);
        case Ornament.settings:
          branch(
            Path()
              ..moveTo(4, 16)
              ..quadraticBezierTo(-13, 5, -27, -15)
              ..moveTo(-10, 5)
              ..lineTo(-6, -12),
            2.4,
            frost: 1,
          );
          at(-15, -3, -.35, .33, plum);
          at(-24, -12, .13, .18, plum);
          oval(-7, -9, 2, 2.7, fill(0xffc0394e));
        default:
          branch(
            Path()
              ..moveTo(5, 8)
              ..quadraticBezierTo(-16, 7, -24, -17),
            2.4,
          );
          leaf(-14, 0, 2.38, 14, 3.4, 0xff5c8051, 0xff94ac53);
          at(-15, -4, .39, .32, () => blossom(1));
          at(-6, 4, 1, .2, () => blossom(1));
      }
    });
    if (wide) return;
    at(14, h * .54, 0, k, () {
      switch (page) {
        case Ornament.library:
          at(0, 2, -.57, .24, () => dragonfly(.3));
        case Ornament.footprints:
          at(0, 7, .44, .36, maple);
        case Ornament.settings:
          for (int i = 0; i < 6; i++) {
            at(0, -1, i * math.pi / 3, 1, () {
              c.drawPath(
                Path()
                  ..lineTo(0, 9)
                  ..moveTo(-3, 5)
                  ..lineTo(0, 3)
                  ..lineTo(3, 5),
                line(dark ? 0xffdbefff : 0xff6599ba, 1.1),
              );
            });
          }
        default:
          at(-4, 2, .72, .24, () => petal(.34, .84));
          at(2, 8, -.2, .24, () => petal(.95, .92));
      }
    });
  }

  void scroll() {
    final k = math.min(1.0, w / 160);
    // 避开侧栏顶部的搜索和导航项，在下方余白里沿水岸纵向铺景。
    final height = math.min(325.0, math.max(0.0, h - 418));
    if (height < 42) return;
    c.saveLayer(Rect.fromLTWH(0, h - height, w, height), fill(0x9dffffff));
    shore(w, h - 20, 17);
    final u = math.min(k, height / 306);
    at(0, h - height * .88, 0, u, () {
      c.scale(-1, -1);
      twig(Ornament.home);
    });
    at(w, h - height * .58, .14, u, () => twig(Ornament.groups));
    at(0, h - height * .21, 0, u, () {
      branch(
        Path()
          ..moveTo(-3, 12)
          ..quadraticBezierTo(26, -41, 64, -36)
          ..lineTo(121, -68)
          ..moveTo(31, -21)
          ..lineTo(38, -65),
        3.6,
      );
      at(108, -59, .46, .72, ginkgo);
      at(68, -40, .19, .41, ginkgo);
      at(35, -57, -.53, .7, maple);
      at(22, -12, .55, .44, maple);
    });
    ring(w * .29, h - 37, 39 * k, .74);
    at(w * .46, h - 42, .64, .31, ginkgo);
    at(w * .61, h - height * .69, -.54, .51 * u, () => dragonfly(.27));
    at(w, h - 23, 0, k * .85, () => twig(Ornament.settings));
    c.restore();
  }

  void panelEdge() {
    c.saveLayer(Rect.fromLTWH(0, h - 85, w, 85), fill(0x72ffffff));
    shore(w, h - 12, 13);
    at(w, h, 0, .92, () => twig(Ornament.home));
    pad(12, h - 10, .94);
    pad(36, h - 7, .69);
    c.restore();
  }

  void cardEdge(Ornament kind, bool winter) {
    final k = math.min(1.0, math.min(w / 156, h / 62));
    c.saveLayer(Rect.fromLTWH(w - 82, 0, 82, h), fill(winter ? 0x85ffffff : 0x74ffffff));
    at(w, winter ? 0 : h, 0, k, () {
      if (winter) c.scale(1, -1);
      switch (kind) {
        case Ornament.history || Ornament.turn || Ornament.analysis:
          at(-14, -9, .72, .53, maple);
          at(-35, -5, -.47, .39, ginkgo);
          ring(-32, 0, 39, .68);
        case Ornament.groups || Ornament.local || Ornament.library || Ornament.account:
          pad(-13, -6, .9);
          pad(-38, -3, .65);
          at(-26, -20, -.26, .32, () => dragonfly(.3));
        case Ornament.calendar || Ornament.week || Ornament.ranking:
          moon(const Offset(-25, -13), 11);
          at(-1, 1, 0, .38, () => twig(Ornament.footprints));
        case Ornament.detail || Ornament.bookmark:
          ring(-25, -3, 42, .85);
          at(-28, -17, -.08, .44, () => swallow(.3));
        default:
          at(0, 0, 0, .61, () => twig(winter ? Ornament.settings : kind));
      }
    });
    c.restore();
  }

  void emptyPond() {
    ring(-4, 17, 37, .9);
    at(-6, -2, .49, .64, () => swallow(.72));
    at(30, 14, -.22, .24, () => petal(1.3, .8));
  }

  void caption() {
    ring(w * .52, h * .72, w * .4, .7);
    at(w * .57, h * .48, -.12, math.min(h / 48, w / 107), () => swallow(.35));
  }

  void buttonEdge() {
    final k = math.min(w / 135, h / 48);
    at(w, h, 0, k, () {
      c.drawPath(
        Path()
          ..moveTo(0, -30)
          ..quadraticBezierTo(-10, -5, -46, 0),
        line(0x87ffdfa0, 1.25),
      );
      at(-16, -7, .65, .43, ginkgo);
      leaf(-23, -5, 3.62, 16, 3.5, 0xffac843f, 0xffffe8ab);
    });
  }
}
