part of 'landscape.dart';

// 每张图集由三幅等宽的透明原画组成。子页只取当前组，不加载首页的动作图集。
enum _LanternPlace {
  reading(Ornament.detail, 'details', 0, 234),
  stacks(Ornament.series, 'details', 1, 212),
  gate(Ornament.login, 'details', 2, 182),
  trail(Ornament.search, 'browse', 0, 185),
  chest(Ornament.groups, 'browse', 1, 184),
  pack(Ornament.local, 'browse', 2, 191),
  diary(Ornament.history, 'history', 0, 204),
  moon(Ornament.calendar, 'history', 1, 202),
  valley(Ornament.analysis, 'history', 2, 246);

  const _LanternPlace(this.page, this.sheet, this.column, this.width);
  final Ornament page;
  final String sheet;
  final int column;
  final double width;
  static _LanternPlace? forPage(Ornament page) => values.where((p) => p.page == page).firstOrNull;
  double scale(Size size) => math.min(1.65, math.min(size.width / 390, size.height / (page.isDetail ? 740 : 545)));
}

// 只延长详情的滚动末端，首屏按钮和封面的位置保持不变。
double detailBottomInset(BuildContext context, Ornament page) {
  if (BookTheme.of(context) != BookTheme.lantern) return 20;
  final size = MediaQuery.sizeOf(context);
  final place = page == Ornament.series ? _LanternPlace.stacks : _LanternPlace.reading;
  final width = place.width * place.scale(size);
  if (isDesktop && (size.width - 1280) / 2 >= width) return 20;
  return width * (page == Ornament.series ? 1.02 : .89);
}

class _LanternPage extends CustomPainter {
  final _Scenery art;
  final _LanternPlace place;
  final ui.Image atlas;
  const _LanternPage(this.art, this.place, this.atlas);

  @override
  bool shouldRepaint(_LanternPage old) => old.atlas != atlas || art.shouldRepaint(old.art);

  @override
  void paint(Canvas c, Size size) {
    if (size.isEmpty) return;
    final k = place.scale(size);
    final w = size.width / k, h = size.height / k;
    final u = art.enter;
    final sway = art.sway;
    final ink = _LanternArt(art, c);
    final gate = place == _LanternPlace.gate;
    final trail = place == _LanternPlace.trail;
    final valley = place == _LanternPlace.valley;
    final left = trail || place == _LanternPlace.diary || place == _LanternPlace.stacks;
    final rail = trail && isDesktop ? (size.width >= 1060 ? 212 : 76) / k : 0.0;
    // 登录表单最大宽度 426，门楼优先放在侧边，窄屏则利用表单下方的空位。
    final width = gate
        ? math.min(place.width, math.max(72.0, math.max(w - 458 / k, h - 560 / k) / 2))
        : place.width;
    final x = left ? rail + width * .52 : w - width * .52;
    final y = -width * .5 + (valley ? 19.0 : -4.0);
    final dir = left ? -1.0 : 1.0;
    c.save();
    c.clipRect(Offset.zero & size);
    c.translate(0, size.height);
    c.scale(k);
    ink.distance(w, place);
    if (u > 0) {
      final center = Offset(x + dir * (1 - u) * (trail ? 112 : 42), y + (1 - u) * (gate ? 18 : 48));
      c.save();
      c.translate(center.dx, center.dy);
      c.rotate(
        sway *
            (trail
                ? .045
                : place == _LanternPlace.diary
                ? -.22
                : .014),
      );
      if (!valley) {
        c.save();
        c.translate(0, width * .43);
        c.scale(1, .13);
        art._glow(c, Offset.zero, width * .55, Colors.black.withValues(alpha: u * (art.dark ? .48 : .23)));
        c.restore();
      }
      c.scale(width);
      _subject(ink, u);
      c.restore();
    }
    if (trail) {
      for (int i = 0; i < 6; i++) {
        final f = _beat(art.arrival, .04 + i * .085, .27 + i * .085);
        if (f > 0) {
          ink.paw(
            Offset(x + width * .41 + i * math.min(27.0, (w - x - width * .41 - 14) / 5), -29 - i * i * 3.7 - 9 * (i % 2)),
            f * (.86 - i * .06),
            1.3 - i * .19,
          );
        }
      }
    }
    if (valley) ink.festival(w, x);
    c.restore();
  }

  void _subject(_LanternArt ink, double u) {
    final c = ink.c;
    final dim = atlas.height.toDouble();
    final src = Rect.fromLTWH(place.column * dim, 0, dim, dim);
    const dst = Rect.fromLTWH(-.5, -.5, 1, 1);
    // 去掉图集边缘的半透明纸雾，保留狐狸细毛。夜间压低漫反射，局部暖光再单独叠上。
    final dark = art.dark;
    final alpha = u * (dark ? .91 : .88);
    // 把淡入系数放在去雾之后，避免入场前半段被透明度阈值完全抹掉。
    // dart format off
    final filter = ColorFilter.matrix([
      dark ? .88 : 1, 0, 0, 0, 0,
      0, dark ? .78 : 1, 0, 0, 0,
      0, 0, dark ? .66 : 1, 0, 0,
      0, 0, 0, 3 * alpha, -510 * alpha,
    ]);
    // dart format on
    final motion = math.sin(u * math.pi);
    final swing = art.sway;
    if (u == 1 || place == _LanternPlace.diary || place == _LanternPlace.moon || place == _LanternPlace.valley) {
      c.drawImageRect(
        atlas,
        src,
        dst,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..colorFilter = filter,
      );
    } else {
      // 部分 Impeller 设备的 drawVertices 不应用去雾矩阵。在局部图层合成时统一处理。
      c.saveLayer(dst.inflate(.1), Paint()..colorFilter = filter);
      _lanternMesh(c, atlas, src, 22, 22, (x, y) {
        var p = Offset(x, y);
        switch (place) {
          case _LanternPlace.reading:
            final head = _weight(.18, .34, x) * (1 - _weight(.54, .66, x)) * (1 - _weight(.54, .72, y));
            p = _pivot(p, const Offset(.43, .59), -.12 * swing * head);
            p += Offset(0, -.042 * motion * head + .047 * swing * _weight(.66, .88, x) * _weight(.38, .76, y));
          case _LanternPlace.stacks:
            final tail = _weight(.61, .7, x) * (1 - _weight(.78, .83, x)) * _weight(.25, .39, y) * (1 - _weight(.4, .5, y));
            p += Offset(.055 * swing * tail, 0);
          case _LanternPlace.gate:
            // 两扇门向内打开，门楣与门槛固定，狐脸从门缝里探出。
            final door = _weight(.15, .25, y) * (1 - _weight(.79, .89, y));
            final edge = _weight(.22, .45, x) * (1 - _weight(.55, .78, x));
            final turn = _weight(.43, .52, y) * (1 - _weight(.72, .81, y)) * edge;
            p += Offset((.51 - x) * edge * door * (1 - u) * .61 + .032 * swing * turn, .05 * turn * (1 - u));
          case _LanternPlace.trail:
            final head = _weight(.59, .77, x) * _weight(.41, .61, y);
            p = _pivot(p, const Offset(.67, .64), -.43 * motion * head);
            p += Offset(.09 * swing * (1 - _weight(.26, .61, y)), 0);
          case _LanternPlace.chest:
            final lid = 1 - _weight(.17, .49, y);
            p += Offset(-.075 * (1 - u) * lid, (.23 * (1 - u) - .042 * swing) * lid);
          case _LanternPlace.pack:
            final breathing = _weight(.17, .32, x) * (1 - _weight(.73, .87, x)) * (1 - _weight(.19, .41, y));
            p += Offset(.046 * swing * _weight(.53, .78, x) * _weight(.29, .59, y), -.026 * motion * breathing);
          default:
            break;
        }
        return p + dst.topLeft;
      });
      c.restore();
    }
    void light(double x, double y, double r, {double delay = 0}) {
      final f = _beat(art.arrival, .15 + delay, .68 + delay);
      final p = Offset(x - .5, y - .5);
      art._glow(c, p, r, const Color(0xffffa128).withValues(alpha: f * (dark ? .53 : .19)));
      art._glow(c, p, r * .26, const Color(0xfffff1af).withValues(alpha: .71 * f));
    }

    switch (place) {
      case _LanternPlace.reading:
        light(.144, .487, .29 + .036 * swing);
      case _LanternPlace.stacks:
        light(.086, .44, .18);
        light(.36, .19, .21, delay: .1);
        light(.7, .53, .17, delay: .2);
      case _LanternPlace.gate:
        light(.133, .347, .22);
        light(.891, .347, .22, delay: .1);
      case _LanternPlace.chest:
        light(.51, .49, .21);
      case _LanternPlace.pack:
        light(.178, .61, .18);
      case _LanternPlace.diary:
        ink.handwriting(u);
      case _LanternPlace.moon:
        art._glow(c, const Offset(.025, -.18), .25, const Color(0xffffe4ab).withValues(alpha: u * (dark ? .42 : .17)));
        if (u < 1) {
          final drop = (u * 3) % 1;
          c.drawCircle(Offset(-.096 + .012 * drop, .015 + .045 * drop), .01 * motion, ink.fill(const Color(0xffc2f2ef)));
        }
        ink.paw(const Offset(.253, .291), .005 * u, -.17);
      case _LanternPlace.valley:
        light(.67, .26, .17);
        light(.31, .72, .14, delay: .16);
        light(.77, .51, .15, delay: .24);
      case _LanternPlace.trail:
        break;
    }
  }
}

extension _LanternAccents on _LanternArt {
  void pageCanopy(double w, Ornament page) {
    switch (page) {
      case Ornament.series || Ornament.groups || Ornament.login:
        canopy(w, page == Ornament.series ? Ornament.library : Ornament.settings);
        if (page == Ornament.login) {
          light(Offset(w - 54, 71), 1, 0);
          light(const Offset(42, 53), .72, -.06);
        }
      case Ornament.search || Ornament.local:
        canopy(w, Ornament.footprints);
        if (page == Ornament.local) light(Offset(w - 48, 63), .87, .12);
      case Ornament.history:
        branch(const Offset(-5, 9), 1.1, .27);
        for (int i = 0; i < 6; i++) {
          c.drawLine(Offset(w - 10 - i * 8, -1), Offset(w - 10 - i * 8, 34 + 14 * math.cos(i * 2.4)), line(green, .8, 2));
        }
      case Ornament.calendar:
        c.drawCircle(Offset(w - 72, 41), 36, fill(gold, .69));
        branch(Offset(w, 60), -.91, .27);
      case Ornament.analysis:
        for (int i = 0; i < 5; i++) {
          skyLamp(Offset(i.isEven ? w - 23 - i * 16 : 22 + i * 18.0, 12 + 17.0 * i), .38 + i * .09, .9);
        }
      default:
        canopy(w, Ornament.home);
    }
  }

  void distance(double w, _LanternPlace place) {
    final approach = art.approach;
    final indoors = place.sheet == 'details' || place == _LanternPlace.pack || place == _LanternPlace.chest;
    final wash = Rect.fromLTWH(0, -310, w, 310);
    c.drawRect(
      wash,
      Paint()
        ..shader = ui.Gradient.linear(
          wash.topLeft,
          wash.bottomLeft,
          [green.withAlpha(0), green.withValues(alpha: .09), gold.withValues(alpha: .20)],
          [0, .78, 1],
        ),
    );
    c.save();
    c.translate(0, 28 * approach);
    if (indoors) {
      final rail = art.dark ? gold : green;
      for (final x in [12.0, 21.0, 51.0, w - 12, w - 21, w - 51]) {
        c.drawLine(
          Offset(x, -300),
          Offset(x, 0),
          Paint()
            ..strokeWidth = 3
            ..shader = ui.Gradient.linear(Offset(x, -300), Offset(x, 0), [rail.withAlpha(0), rail.withAlpha(55)]),
        );
      }
      for (final y in [-15.0, -23.0, -51.0]) {
        c.drawLine(Offset(0, y), Offset(w, y), line(rail, .19, 1.6));
      }
    } else {
      for (int j = 0; j < 3; j++) {
        final ridge = Path()..moveTo(0, 0);
        for (int i = 0; i <= 60; i++) {
          final x = w * i / 60;
          ridge.lineTo(x, -105 + j * 32 + 22 * math.sin(x * .024 + j * 5) + 8 * math.cos(i * 1.27));
        }
        ridge.lineTo(w, 0);
        c.drawPath(ridge, fill(green, .088));
      }
    }
    c.save();
    if (place == _LanternPlace.trail || place == _LanternPlace.stacks || place == _LanternPlace.diary) {
      c.translate(w, 0);
      c.scale(-1, 1);
    }
    switch (place) {
      case _LanternPlace.valley:
        pavilion(const Offset(48, -58), .34);
      case _LanternPlace.chest:
        branch(const Offset(0, -156), .87, .24, alpha: .76);
        c.translate(73, -140);
        c.rotate(.27 * art.sway);
        final cord = line(const Color(0xffa33523), .83, 2);
        c.drawLine(Offset.zero, const Offset(0, 37), cord);
        c.drawCircle(const Offset(0, 55), 20, line(gold, .67, 2));
        c.drawCircle(const Offset(0, 55), 14, line(green, .64, 9));
        c.drawCircle(const Offset(0, 55), 11, line(gold, .74, 1));
        c.drawLine(const Offset(0, 74), const Offset(0, 113), cord..strokeWidth = 6);
        c.drawCircle(const Offset(0, 81), 4, fill(gold, .92));
      case _LanternPlace.moon:
        branch(const Offset(-8, -173), .95, .45, alpha: .64);
        for (int i = 0; i < 4; i++) {
          final phase = art.enter + i * .18;
          c.drawOval(
            Rect.fromCenter(center: const Offset(83, -35), width: 34 + 94 * phase, height: 6 + 16 * phase),
            line(gold, .66 - i * .1, 1.15),
          );
        }
        c.drawCircle(Offset(83, -38 - 57 * (1 - art.enter)), 3, fill(gold, .75));
      case _LanternPlace.diary:
        c.translate(0, -30);
        c.rotate(-.34);
        branch(Offset.zero, .87, -.47, alpha: .64);
        for (final d in [0.0, 9.0, 18.0]) {
          c.drawLine(Offset(0, d), Offset(110, d), line(green, .47, 7));
          c.drawLine(Offset(87, d - 3), Offset(87, d + 3), line(gold, .86, 2));
        }
      case _LanternPlace.stacks:
        for (int i = 0; i < 3; i++) {
          light(Offset(27 + i * 47.0, -164 + i * 62), .80 - i * .12, art.sway * (.27 - i * .045), alpha: .83 - i * .17);
        }
      case _LanternPlace.gate || _LanternPlace.trail:
        grove(.54);
        branch(const Offset(-18, 0), 1.16, -.68, alpha: .67);
      case _LanternPlace.reading || _LanternPlace.pack:
        branch(const Offset(-18, 0), 1.16, -.68, alpha: .67);
        if (place == _LanternPlace.pack) {
          for (int i = 0; i < 4; i++) {
            paw(Offset(36 + i * 29.0, -93 + 15.0 * i), .65, .92 + i * .3);
          }
        } else {
          light(Offset(65, -79 - 21 * art.enter), .73, art.sway * .22, alpha: .79);
        }
    }
    c.restore();
    c.restore();
  }

  void handwriting(double u) {
    c.save();
    c.translate(-.15, .084);
    c.rotate(-.32);
    c.scale(.0016);
    branch(Offset.zero, .89 * _beat(u, .03, .88), -1.35, alpha: .73);
    c.restore();
  }

  void skyLamp(Offset pos, double k, double a) {
    if (a <= 0) return;
    c.save();
    c.translate(pos.dx, pos.dy);
    c.scale(k);
    art._glow(c, Offset.zero, 38, const Color(0xffffa336).withValues(alpha: .5 * a));
    final shade = Path()
      ..moveTo(-11, -15)
      ..quadraticBezierTo(1, -22, 12, -15)
      ..lineTo(8, 11)
      ..quadraticBezierTo(0, 16, -8, 11)
      ..close();
    c.drawPath(
      shade,
      Paint()
        ..shader = ui.Gradient.linear(const Offset(0, -17), const Offset(0, 12), [
          const Color(0xffc44913).withValues(alpha: a),
          const Color(0xffffdf73).withValues(alpha: a),
        ]),
    );
    c.drawOval(const Rect.fromLTWH(-7, 8, 14, 5), fill(const Color(0xfffff5af), a));
    c.drawLine(const Offset(0, 11), const Offset(-2, 20), line(gold, a, 1.2));
    c.restore();
  }

  void festival(double w, double x) {
    for (int i = 0; i < 10; i++) {
      final p = _beat(art.arrival, .025 * i, .67 + .031 * i);
      final pos = Offset(
        22 + ((x + (i + 1) * w * .382) % (w - 44)) + 12 * math.sin(i + p * 3),
        -24 - p * (86 + (i * 57) % 213),
      );
      skyLamp(pos, .24 + .11 * (i % 5), p * .87);
    }
  }
}

class LanternFlight extends CustomPainter {
  final double t;
  final bool series;
  const LanternFlight(this.t, {required this.series});

  @override
  void paint(Canvas c, Size size) {
    if (t <= 0 || t >= 1) return;
    final f = math.sin(math.pi * t);
    final ink = _LanternArt(const _Scenery(BookTheme.lantern, true, _Scene.cover), c);
    if (series) {
      // 阁中两侧悬灯从封面后错开升起。
      for (final left in [true, false]) {
        final v = left ? t : _beat(t, .08, 1);
        final k = math.min(.58, size.width / 320);
        ink.light(
          Offset(left ? -17 * f : size.width + 17 * f, size.height * (.91 - .69 * v)),
          k,
          .26 * math.sin(6 * v),
          alpha: f,
        );
      }
    } else {
      // 灯下取书，爪印沿书口逐个出现。
      for (int i = 0; i < 4; i++) {
        final p = _beat(t, i * .112, .60 + i * .112);
        final k = math.sin(p * math.pi);
        if (k > 0) ink.paw(Offset(size.width + 13 * f, size.height * (.82 - i * .16)), k * .81, .36);
      }
    }
    for (int i = 0; i < 10; i++) {
      ink.spark(Offset(i.isEven ? -8 - 9 * f : size.width + 8 + 9 * f, (i / 11 + .13 * t) * size.height), f);
    }
  }

  @override
  bool shouldRepaint(LanternFlight old) => old.t != t || old.series != series;
}
