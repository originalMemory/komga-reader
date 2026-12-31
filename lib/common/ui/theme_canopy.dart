part of 'landscape.dart';

Widget _stillScene(_Scenery art) {
  final background = CustomPaint(painter: art);
  if (art.scene == _Scene.panel) return background;
  if (!_HomeBackdrop.scenes.contains(art.ornament)) {
    return ClipRect(child: _PageEntrance(key: ValueKey(art.ornament), art: art));
  }
  if (art.style == BookTheme.seasons) return _pondStage(art, art.ornament, art.ornament, 1);
  return Stack(
    fit: StackFit.expand,
    children: [
      art.style == BookTheme.lantern ? _LanternStage(art, null, 0) : RepaintBoundary(child: background),
      _canopy(art, art.ornament),
    ],
  );
}

/// 动画跟随背景的挂载周期。返回已有路由、切换明暗和调整尺寸时保留进度。
class _PageEntrance extends StatelessWidget {
  final _Scenery art;
  const _PageEntrance({super.key, required this.art});

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final seasons = art.style == BookTheme.seasons;
    final jade = art.ornament.isDetail && art.style == BookTheme.jade;
    final ownSky = jade || (art.ornament.isDetail && art.style == BookTheme.petal);
    Widget? background;
    if (jade) {
      final mountains = _Scenery(art.style, art.dark, _Scene.page, ornament: art.ornament, layer: _HomeLayer.room);
      background = _StaticArt(mountains);
    } else if (seasons) {
      background = art.ornament.isDetail ? _StaticArt(art) : RepaintBoundary(child: CustomPaint(painter: art));
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduced ? 1 : 0, end: 1),
      duration: const Duration(milliseconds: 1100),
      child: background,
      builder: (_, t, bank) {
        final time = reduced ? 1.0 : t;
        final scene = _Scenery(
          art.style,
          art.dark,
          _Scene.page,
          ornament: art.ornament,
          arrival: time,
          layer: jade ? _HomeLayer.objects : null,
        );
        return Stack(
          fit: StackFit.expand,
          children: [
            // 四时的顶枝与水岸同层，保持纸面铺满，只让两岸从边缘入画。
            if (seasons) Transform.scale(scaleY: 1 + .14 * scene.approach, child: bank),
            if (jade)
              LayoutBuilder(
                builder: (_, bounds) => Transform.translate(
                  offset: Offset(0, scene.mountainOffset * _backdropScale(bounds.biggest)),
                  child: bank,
                ),
              ),
            if (art.style == BookTheme.lantern)
              _LanternStage(scene, null, 0)
            else
              RepaintBoundary(
                child: CustomPaint(painter: seasons ? _Arrival(art.ornament, art.dark, time) : scene),
              ),
            if (!seasons && !ownSky)
              _canopy(
                art,
                art.ornament,
                travel: scene.approach,
                direction: art.style == BookTheme.petal ? -1 : 1,
                dive: art.style == BookTheme.tide,
              ),
          ],
        );
      },
    );
  }
}

// 只合成顶部区域。转场沿用场景时间线，画笔只在端点或明暗变化时重绘。
Widget _canopy(_Scenery art, Ornament page, {double travel = 0, double direction = 1, bool dive = false}) {
  final main = _HomeBackdrop.scenes.contains(page);
  final opacity = switch (art.style) {
    BookTheme.lantern => main ? .55 : .31,
    BookTheme.folio => main ? .24 : .54,
    BookTheme.orrery => main ? .34 : .68,
    BookTheme.tide => main ? .36 : .36 * .71,
    _ => main ? .34 : .34 * .71,
  };
  return Align(
    key: ValueKey(page),
    alignment: Alignment.topCenter,
    child: FractionallySizedBox(
      widthFactor: 1,
      heightFactor: art.style == BookTheme.tide ? .51 : .34,
      child: Opacity(
        opacity: opacity * (1 - travel),
        child: Transform.scale(
          alignment: Alignment(dive ? 0 : -direction, 1),
          scaleX: 1 + travel * (dive ? .025 : .076),
          scaleY: 1 + travel * (dive ? .36 : .11),
          child: RepaintBoundary(child: CustomPaint(painter: _Canopy(art, page))),
        ),
      ),
    ),
  );
}

Widget _withCanopy(Widget stage, _Scenery art, _Cut cut, double t) {
  final p = _beat(t, .18, .82);
  final direction = switch (art.style) {
    BookTheme.jade => cut == _Cut.librarySettings || cut == _Cut.libraryFootprints ? 1.0 : -1.0,
    BookTheme.petal => -1.0,
    _ => 1.0,
  };
  final dive = art.style == BookTheme.tide && cut == _Cut.homeLibrary;
  // Stack 不会裁掉 Transform 在布局边界之外绘制的部分。
  return ClipRect(
    child: Stack(
      fit: StackFit.expand,
      children: [
        stage,
        if (p < 1) _canopy(art, cut.a, travel: p, direction: direction, dive: dive),
        if (p > 0) _canopy(art, cut.b, travel: 1 - p, direction: -direction, dive: dive),
      ],
    ),
  );
}

class _Canopy extends CustomPainter {
  final _Scenery art;
  final Ornament page;
  const _Canopy(this.art, this.page);

  @override
  bool shouldRepaint(_Canopy old) => old.page != page || old.art.style != art.style || old.art.dark != art.dark;

  @override
  void paint(Canvas c, Size size) {
    if (size.isEmpty) return;
    final k = math.min(1.55, math.min(size.width / 390, size.height / 190));
    final w = size.width / k;
    final dark = art.dark;
    final family = switch (page) {
      Ornament.series || Ornament.groups || Ornament.local => Ornament.library,
      Ornament.history || Ornament.calendar || Ornament.analysis => Ornament.footprints,
      Ornament.login => Ornament.settings,
      _ => page,
    };
    c.save();
    c.clipRect(Offset.zero & size);
    c.scale(k);
    if ((art.style == BookTheme.jade || art.style == BookTheme.petal) &&
        (page == Ornament.home || page == Ornament.footprints)) {
      c.translate(w, 0);
      c.scale(-1, 1);
    }
    // 顶部主色留在边角，压低所有经过标题带的线条。
    switch (art.style) {
      case BookTheme.lantern:
        final ink = _LanternArt(art, c);
        if (_HomeBackdrop.scenes.contains(page)) {
          ink.canopy(w, page);
        } else {
          ink.pageCanopy(w, page);
        }
      case BookTheme.plain:
      case BookTheme.seasons:
        break;
      case BookTheme.jade:
        final river = _Jade(art, c);
        final mist = river.tone(0xff73a8a0, 0xff76b0bd);
        final rng = math.Random(page.index + 6);
        for (var i = 0; i < 3; i++) {
          final cloud = Path()
            ..moveTo(0, -2)
            ..lineTo(w, -2);
          for (var j = 20; j >= 0; j--) {
            final u = j / 20;
            final y = 27 + 24 * i + 20 * math.cos(7 * u + i * 1.7) + rng.nextDouble() * 9;
            cloud.quadraticBezierTo(w * (u + .025), y + 1, w * u, y);
          }
          c.drawPath(cloud, river.wash(0, 111, [mist.withAlpha(111), mist.withAlpha(12)]));
        }
        art._glow(c, Offset(w * .62, 0), 132, river.light.withAlpha(110));
        switch (family) {
          case Ornament.library:
            river.at(Offset(w + 4, -38), .77, () {
              c.scale(-1, -1);
              river._pineBough(360, 0);
            });
          case Ornament.footprints when page == Ornament.calendar:
            river.spray(Offset(w + 4, 14), .85, .8);
          case Ornament.footprints:
            river.at(Offset(w + 2, -95), .7, () {
              c.scale(-1, -1);
              river._maples(390, 0);
            });
          case Ornament.settings:
            river.spray(Offset(w + 8, 5), 1.05, .9);
            river.spray(Offset(w - 41, -6), .75, .8);
          default:
            river.at(Offset(w + 8, -104), .66, () {
              c.scale(-1, -1);
              river._pineBough(376, 0);
            });
        }
      case BookTheme.petal:
        final garden = _Petal(art, c);
        switch (family) {
          case Ornament.library:
            garden.at(Offset(w + 5, -18), () => garden.vine(.94), scale: .82, angle: -.08);
          case Ornament.footprints:
            garden.at(Offset(w + 8, -13), () => garden.sprigOfGold(.96), scale: .78, angle: -.07);
          case Ornament.settings:
            garden.at(Offset(w + 6, 96), () => garden.jadeBranch(.94), angle: .17, scale: .88);
          default:
            garden.at(
              Offset(w + 9, -18),
              () {
                c.scale(-1, 1);
                garden.peach(.95);
              },
              scale: .75,
              angle: -.19,
            );
        }
        final sprig = family == Ornament.footprints && page != Ornament.footprints;
        if (sprig) {
          c.drawPath(
            Path()
              ..moveTo(w - 38, 18)
              ..quadraticBezierTo(w - 69, 100, w - 182, 104),
            garden.pen(garden.stem, .74, 1.6),
          );
        }
        for (var i = 0; i < 4; i++) {
          final p = Offset(w - (62 + i * 37), 87 + 17 * math.sin(page.index + i * 2.6) + i * 9);
          if (sprig) {
            final u = .25 + i * .23;
            final node = Offset(w - 38 - 62 * u - 82 * u * u, 18 + 164 * u - 78 * u * u);
            final end = Offset(node.dx - 13, node.dy + 9 + 6 * math.sin(page.index + i));
            c.drawLine(node, end, garden.pen(garden.stem, .69, 1));
            garden.leaf(node, i.isEven ? 3.65 : 1.75, 19.0 + 5 * i, .83);
            for (var j = 0; j < 4; j++) {
              garden.osmanthus(end + Offset.fromDirection(j * 2.4, 3 + j * 1.6), 3 + i * .57, .91);
            }
          } else if (family == Ornament.footprints) {
            garden.osmanthus(p, 3 + i * .76, .86);
          } else {
            _drift(c, p, .62 + .08 * i, i * 1.32 + .49, garden._tint(family));
          }
        }
      case BookTheme.orrery:
        final sky = _Orrery(art, c);
        if (!_HomeBackdrop.scenes.contains(page)) {
          sky._nightSky(w, page);
          break;
        }
        final x = w * (family == Ornament.footprints ? .64 : .8);
        art._glow(c, Offset(x, 7), 173, art.ink.withAlpha(115));
        final rng = math.Random(76 + page.index);
        for (var i = 0; i < w / 8; i++) {
          final y = rng.nextDouble() * 142;
          final q = Offset(rng.nextDouble() * w, y);
          c.drawCircle(
            q,
            .4 + rng.nextDouble() * 1.35,
            sky.fill((i.isEven ? art.light : art.ink).withValues(alpha: 1 - y / 145)),
          );
        }
        if (family == Ornament.footprints) {
          art._constellation(c, Offset(w - 166, 85), .91);
          art._trail(c, Offset(w - 185, 38), 74, .88);
        } else if (family == Ornament.settings) {
          art._moon(c, Offset(w - 60, 32), 19, .94);
          for (var i = 0; i < 3; i++) {
            final radius = 146.0 + 11 * i;
            c.drawCircle(Offset(w - 76, -100), radius, sky.line(art.ink.withAlpha(118), .85));
          }
        } else {
          sky.at(Offset(w - 60, -62), () {
            final orbit = Rect.fromCenter(center: Offset.zero, width: 378, height: 164);
            for (final d in [-8.0, 0.0, 18.0]) {
              c.drawOval(orbit.inflate(d), sky.line(d == 0 ? sky.brass : art.ink.withAlpha(130), d == 0 ? 1.6 : .85));
            }
            if (family == Ornament.library) sky._ticks(128, 80, .29);
            art._planet(c, const Offset(-153, 48), 10);
            sky.star(const Offset(-76, 77), 5);
          }, angle: -.29);
        }
      case BookTheme.tide:
        final water = _TideView(art, c, w, 0);
        final blue = water.sea(0xff4793ac, 0xff5ba2be);
        final focus = family == Ornament.home || family == Ornament.footprints ? w * .76 : w * .55;
        final rng = math.Random(63 + page.index);
        final depth = size.height / k;
        c.drawRect(
          Rect.fromLTWH(0, 0, w, depth),
          water.wash(0, depth, [blue.withAlpha(152), blue.withAlpha(43), blue.withAlpha(0)]),
        );
        // 细长的渐变光斑让边缘自然消散，避免亮带横切书名。
        for (var i = 0; i < 15; i++) {
          final x = focus + (rng.nextDouble() - .5) * w * .91;
          c.save();
          c.translate(x, -9);
          c.skew(((x - focus) / w) * .72 - .38, 0);
          c.scale(.06 + rng.nextDouble() * .19, depth / 190);
          art._glow(c, Offset.zero, 98 + rng.nextDouble() * 87, water.foam.withAlpha(154));
          c.restore();
        }
        for (var i = 0; i < w * .19; i++) {
          final p = Offset(w * rng.nextDouble(), math.pow(rng.nextDouble(), 2) * 34.0);
          c.drawOval(
            Rect.fromCenter(center: p, width: 6 + rng.nextDouble() * 39, height: .7 + rng.nextDouble() * 2.8),
            water.fill(water.foam.withValues(alpha: .35 + rng.nextDouble() * .61)),
          );
        }
        if (family == Ornament.library || family == Ornament.settings) {
          art._bubbles(c, Offset(w - 38, 106), .76);
          art._bubbles(c, Offset(w - 67, 74), .57);
        } else {
          art._shoal(c, Offset(w - 89, 76), .75, .72);
        }
      case BookTheme.folio:
        final room = _Folio(art, c);
        if (!_HomeBackdrop.scenes.contains(page)) {
          room._bookshop(w, page);
          break;
        }
        final shade = room._tone(0xff80502e, 0xffd79f60);
        final light = dark ? _Folio.gold : _Folio.cream;
        final glass = Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [shade.withAlpha(126), shade.withAlpha(0)],
          ).createShader(Rect.fromLTWH(0, 0, w, 145));
        c.drawRect(Rect.fromLTWH(0, 0, w, 145), glass);
        c.save();
        c.translate(w - 32, 0);
        c.skew(-.53, 0);
        for (var i = 0; i < 5; i++) {
          final ray = page == Ornament.library ? [_Folio.gold, _Folio.green, _Folio.wax][i % 3] : light;
          final r = Rect.fromLTWH(-i * 53.0, -5, 46, 157);
          c.drawRect(
            r,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [ray.withAlpha(page == Ornament.library ? 100 : 170), ray.withAlpha(0)],
              ).createShader(r),
          );
        }
        c.restore();
        if (page == Ornament.library) break;
        if (page == Ornament.settings) {
          room._at(w - 21, -17, .81, () {
            room._gear(56, 24, -.14);
            room._at(-83, 10, 1, () => room._gear(28, 12, .13));
          });
        } else if (family == Ornament.footprints) {
          final cord = Path()
            ..moveTo(w - 218, -2)
            ..quadraticBezierTo(w - 104, 58, w, 16);
          room._stroke(cord, shade, .98);
          for (var i = 0; i < 5; i++) {
            final u = .88 - i * .17;
            final p = Offset(w - 218 + 228 * u - 10 * u * u, -2 + 120 * u - 102 * u * u + 4);
            art._glow(c, p, 19, _Folio.gold);
            room._oval(p.dx, p.dy, 3.1, 4.3, light);
          }
        } else {
          for (var i = 0; i < 3; i++) {
            final x = w - 18 - i * 33.0;
            final h = 94 - i * 26.0;
            c.drawPath(
              Path()
                ..moveTo(x, -1)
                ..quadraticBezierTo(x - 13, h * .4, x + 5, h),
              art._pen(room.wood, .79, 1.3),
            );
            for (var j = 0; j < 6; j++) {
              final u = (j + 1) / 6;
              final dx = x - 26 * u * (1 - u) + 5 * u * u;
              final side = j.isEven ? 1 : -1;
              room._at(dx, h * u, 1, () {
                final leaf = Path()
                  ..moveTo(0, 0)
                  ..quadraticBezierTo(-7, 1, -6, 7)
                  ..lineTo(0, 16)
                  ..quadraticBezierTo(13, 3, 0, 0);
                room._fill(leaf, (dark ? _Folio.gold : _Folio.green).withAlpha(196));
              }, angle: side * .78);
            }
          }
        }
    }
    c.restore();
  }
}

extension _AtlasSky on _Orrery {
  void _nightSky(double w, Ornament page) {
    final dust = math.Random(83 + page.index);
    final mist = tone(0xff7873ae, 0xff736aab);
    final gold = tone(0xff986029, 0xffffd494);
    c.drawRect(Rect.fromLTWH(0, 0, w, 178), gradient(0, 178, [mist.withAlpha(97), mist.withAlpha(29), mist.withAlpha(0)]));
    // 让星云沿弧线聚集，最亮的星落在标题两旁。
    final left = page == Ornament.search || page == Ornament.series || page == Ornament.history || page == Ornament.calendar;
    if (left) {
      c.translate(w, 0);
      c.scale(-1, 1);
    }
    final trail = Path()
      ..moveTo(w + 10, -9)
      ..cubicTo(w - 45, 74, w - 88, 14, w - 210, 92);
    final arc = trail.computeMetrics().first;
    for (int i = 0; i < 73; i++) {
      final t = dust.nextDouble();
      final p = arc.getTangentForOffset(t * arc.length)!.position + Offset(0, dust.nextDouble() * 32 - 16);
      art._glow(c, p, 9 + 27 * dust.nextDouble(), (i % 4 == 0 ? _Orrery.ivory : mist).withAlpha(((1 - t) * 55).round()));
    }
    for (int i = 0; i < w * .28; i++) {
      final p = Offset(w * dust.nextDouble(), 128.0 * math.pow(dust.nextDouble(), 1.8));
      c.drawCircle(
        p,
        .4 + 1.2 * dust.nextDouble(),
        fill((i % 3 == 0 ? gold : _Orrery.ivory).withValues(alpha: .88 - p.dy / 148)),
      );
    }
    void spark(Offset p, double radius) {
      art._glow(c, p, radius * 2.7, _Orrery.gold.withAlpha(151));
      for (int j = 0; j < 8; j++) {
        c.drawLine(p, p + Offset.fromDirection(j * math.pi / 4, j.isEven ? radius : radius * .55), line(gold, .85));
      }
      star(p, radius * .62);
    }

    switch (page) {
      case Ornament.series || Ornament.local:
        final points = page == Ornament.series
            ? const [
                Offset(18, 83),
                Offset(45, 99),
                Offset(76, 77),
                Offset(61, 63),
                Offset(18, 83),
                Offset(12, 26),
                Offset(62, 12),
              ]
            : const [Offset(12, 113), Offset(37, 76), Offset(69, 86), Offset(74, 54), Offset(107, 33)];
        Offset pos(Offset p) => Offset(w - p.dx, p.dy);
        c.drawPath(Path()..addPolygon(points.map(pos).toList(), false), line(gold.withAlpha(191), 1.1));
        for (final (i, p) in points.indexed) {
          spark(pos(p), i.isEven ? 7 : 4);
        }
      case Ornament.login || Ornament.history:
        final count = page == Ornament.login ? 5 : 2;
        for (int i = 0; i < count; i++) {
          final orbit = Path()
            ..moveTo(w + 10, 12 + i * 11)
            ..quadraticBezierTo(w - 73, 18 + i * 10, w - 193 + i * 21, 94 + i * 7);
          c.drawPath(orbit, line(gold.withAlpha(156), .9));
          spark(Offset(w - 193 + i * 21, 94 + i * 7), 3);
        }
        spark(Offset(w - 61, page == Ornament.login ? 53 : 31), 13);
      case Ornament.groups || Ornament.analysis:
        final comet = page == Ornament.groups;
        final curve = comet
            ? (Path()
                ..moveTo(w - 211, 120)
                ..quadraticBezierTo(w - 120, 44, w - 38, 29))
            : trail;
        final track = curve.computeMetrics().first;
        for (int i = 0; i < 102; i++) {
          final t = i / 102;
          final p = track.getTangentForOffset(track.length * t)!.position;
          final amount = comet ? t : 1 - t;
          c.drawCircle(
            p + Offset(0, (dust.nextDouble() - .5) * 19 * (1 - amount)),
            .6 + 1.1 * amount,
            fill(gold.withValues(alpha: .12 + .73 * amount)),
          );
        }
        c.drawPath(curve, line(gold.withAlpha(124), .9));
        spark(track.getTangentForOffset(track.length * (comet ? 1 : .31))!.position, 13);
      case Ornament.search:
        for (int i = 0; i < 48; i++) {
          final t = i / 48;
          final q = Offset(w - 149 * t, 84 - 71 * t + 6 * math.sin(12 * t));
          art._glow(c, q, 18 + dust.nextDouble() * 25, mist.withAlpha(48));
          c.drawCircle(q, 1.1, fill(_Orrery.ivory));
        }
        spark(Offset(w - 80, 43), 11);
      case Ornament.calendar:
        art._moon(c, Offset(w - 91, 32), 20, 1);
        spark(Offset(w - 55, 90), 6);
      default:
        spark(Offset(w - 46, 32), 14);
        spark(Offset(w - 86, 76), 6);
        spark(Offset(w - 21, 102), 4);
    }
  }
}

extension _BookshopLight on _Folio {
  void _bookshop(double w, Ornament page) {
    final rng = math.Random(page.index + 9);
    final amber = _tone(0xffb97634, 0xffd69346);
    final light = dark ? _Folio.gold : _Folio.cream;
    _wash(Rect.fromLTWH(0, 0, w, 170), [amber.withAlpha(84), amber.withAlpha(18), amber.withAlpha(0)]);
    for (int i = 0; i < w * .14; i++) {
      final p = Offset(w * rng.nextDouble(), 104 * rng.nextDouble());
      _oval(p.dx, p.dy, 1, .82, light.withAlpha(169));
    }
    switch (page) {
      case Ornament.detail || Ornament.groups:
        // 窗格的投影在纸面渐淡，彩窗保留拱顶和花心。
        final stained = page == Ornament.groups;
        canvas.save();
        if (!stained) {
          canvas.translate(w, 0);
          canvas.scale(-1, 1);
        }
        canvas.translate(w - 13, -15);
        canvas.skew(-.44, 0);
        for (int j = 0; j < 4; j++) {
          final tint = stained ? [_Folio.wax, _Folio.gold, _Folio.green, _Folio.gold][j] : light;
          _wash(Rect.fromLTWH(-j * 46 - 40, 0, 40, 164), [tint.withAlpha(stained ? 92 : 205), tint.withAlpha(0)]);
        }
        if (!stained) {
          for (int i = 0; i < 4; i++) {
            _wash(Rect.fromLTWH(-i * 46 - 46, 0, 6, 121), [wood.withAlpha(100), wood.withAlpha(0)]);
          }
        }
        canvas.restore();
        if (stained) {
          _at(w - 47, 0, 1, () {
            for (final side in [-1, 1]) {
              final x = side * 22.0;
              final pane = Path()
                ..moveTo(x - 20, 91)
                ..lineTo(x - 20, 42)
                ..relativeQuadraticBezierTo(0, -19, 20, -38)
                ..relativeQuadraticBezierTo(20, 19, 20, 38)
                ..lineTo(x + 20, 91);
              _fill(pane, light.withAlpha(72));
              _stroke(pane, brass.withAlpha(163), 2.1);
              _oval(x, 36, 16, 16, brass.withAlpha(68));
              for (int j = 0; j < 4; j++) {
                _at(x, 36, 1, () => _oval(0, -8, 5, 8, amber.withAlpha(155)), angle: j * math.pi * .5);
              }
              _box(x - 20, 57, 40, 2, brass.withAlpha(126));
              _box(x, 56, 1.5, 33, brass.withAlpha(126));
            }
          });
        } else {
          for (int i = 0; i < 2; i++) {
            _stroke(
              Path()
                ..moveTo(0, 12 + i * 37)
                ..lineTo(135 - i * 28, 76 + i * 21),
              wood.withAlpha(96),
              4,
            );
          }
        }
      case Ornament.series:
        _at(w - 40, -49, .78, () => _lantern(0, .08));
        _at(w - 79, -43, .56, () => _lantern(0, -.06));
      case Ornament.login || Ornament.local:
        if (page == Ornament.login) {
          _ivy(w, 0, 1);
        } else {
          _ivy(w + 12, -5, .77);
          _at(w - 94, 5, .43, () => _ivy(0, 0, 1), angle: .22);
        }
      case Ornament.search || Ornament.history:
        final garland = page == Ornament.history;
        final cord = Path()
          ..moveTo(-6, 58)
          ..quadraticBezierTo(102, 82, 201, -7);
        if (garland) {
          _ivy(0, 0, .46, mirror: true);
          _stroke(cord, brass, 1.3);
        }
        final arc = cord.computeMetrics().first;
        for (int i = 0; i < (garland ? 6 : 17); i++) {
          final p = garland
              ? arc.getTangentForOffset(arc.length * (i + .64) / 6)!.position
              : Offset(rng.nextDouble() * 162, rng.nextDouble() * 100);
          if (garland) _box(p.dx - 1.9, p.dy, 3.8, 8, wood);
          final q = p + Offset(0, garland ? 12 : 0);
          art._glow(canvas, q, garland ? 21 : 7, _Folio.gold.withAlpha(201));
          _oval(q.dx, q.dy, garland ? 4.6 : 1.9, garland ? 6 : 1.9, amber);
          _oval(q.dx, q.dy, garland ? 3.5 : 1.35, garland ? 5 : 1.35, _Folio.cream);
        }
      case Ornament.calendar:
        _at(w - 24, -9, .96, () {
          _gear(67, 26, .09);
          _at(-99, 3, 1, () => _gear(33, 13, .18));
          _oval(0, 0, 15, 15, amber);
        });
      case Ornament.analysis:
        for (int j = 0; j < 3; j++) {
          _at(w - j * 11, 1, 1 - j * .15, () {
            final stem = Path()..quadraticBezierTo(-75, 15, -125, 93);
            _stroke(stem, wood, 1.3);
            final curve = stem.computeMetrics().first;
            for (int i = 0; i < 19; i++) {
              final tip = curve.getTangentForOffset(curve.length * i / 19)!;
              for (final side in [-1, 1]) {
                _at(
                  tip.position.dx,
                  tip.position.dy,
                  1 - i * .044,
                  () => _oval(0, -13, 3.2, 14, brass),
                  angle: -tip.angle + 1.57 + side * .84,
                );
              }
            }
          }, angle: (j - 1) * .39);
        }
      default:
        break;
    }
  }

  void _ivy(double x, double y, double scale, {bool mirror = false}) {
    final color = _tone(0xff47643d, 0xffc1af71);
    _at(x, y, scale, () {
      if (mirror) canvas.scale(-1, 1);
      for (int j = 0; j < 2; j++) {
        final stem = Path()
          ..moveTo(3, -5)
          ..quadraticBezierTo(-52, 19, j == 0 ? -166 : -46, j == 0 ? 56 : 123);
        _stroke(stem, wood, 1.6);
        final curve = stem.computeMetrics().first;
        for (int i = 0; i < 9; i++) {
          final p = curve.getTangentForOffset(curve.length * (i + .68) / 9)!.position;
          final tilt = i.isEven ? .8 : -.62;
          _at(p.dx, p.dy, 1.06 - i * .075, () {
            final leaf = Path()
              ..quadraticBezierTo(-9, -8, -18, 2)
              ..lineTo(-12, 9)
              ..lineTo(-17, 16)
              ..quadraticBezierTo(-5, 12, 0, 31)
              ..quadraticBezierTo(7, 12, 16, 16)
              ..lineTo(12, 9)
              ..lineTo(17, 2)
              ..quadraticBezierTo(8, -7, 0, 0);
            _fill(leaf, Color.lerp(color, brass, (i % 3) * .18)!);
            _stroke(
              Path()
                ..moveTo(0, 28)
                ..lineTo(0, 0)
                ..lineTo(-13, 4)
                ..moveTo(0, 0)
                ..lineTo(14, 4),
              _Folio.cream.withAlpha(164),
              .83,
            );
          }, angle: tilt + j * .33);
        }
      }
    });
  }
}
