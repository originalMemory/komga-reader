part of 'landscape.dart';

// 角色与道具按姿态分格，苔岸单独铺底，按原画比例取景。路由之间复用 Flutter 的图片缓存。
class _LanternStage extends StatefulWidget {
  final _Scenery art;
  final _Cut? cut;
  final double t;
  const _LanternStage(this.art, this.cut, this.t);

  @override
  State<_LanternStage> createState() => _LanternStageState();
}

class _LanternStageState extends State<_LanternStage> {
  ui.Image? _twig;

  @override
  void didUpdateWidget(_LanternStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.art.dark != widget.art.dark) {
      _twig?.dispose();
      _twig = null;
    }
  }

  @override
  void dispose() {
    _twig?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final art = widget.art;
    final place = _LanternPlace.forPage(art.ornament);
    return _LanternSprites(
      place == null ? const ['fox', 'props', 'grove', 'bound'] : [place.sheet],
      (images) => place == null
          ? _LanternScene(
              art, widget.cut, widget.t, images['fox']!.image, images['props']!.image,
              images['grove']!.image, images['bound']!.image,
              widget.cut == null ? null : (_twig ??= _LanternArt.bakeTwig(art)),
            )
          : _LanternPage(art, place, images[place.sheet]!.image),
    );
  }
}

class _LanternSprites extends StatefulWidget {
  final List<String> parts;
  final CustomPainter Function(Map<String, ImageInfo>) painter;
  _LanternSprites(this.parts, this.painter) : super(key: ValueKey(parts.first));

  @override
  State<_LanternSprites> createState() => _LanternSpritesState();
}

class _LanternSpritesState extends State<_LanternSprites> {
  final _images = <String, ImageInfo>{};

  @override
  void initState() {
    super.initState();
    for (final name in widget.parts) {
      final stream = AssetImage('assets/bg/lantern-$name.webp').resolve(ImageConfiguration.empty);
      late final ImageStreamListener listener;
      listener = ImageStreamListener((info, synchronous) {
        stream.removeListener(listener);
        if (!mounted) {
          info.dispose();
          return;
        }
        _images[name] = info;
        if (!synchronous && _images.length == widget.parts.length) setState(() {});
      });
      stream.addListener(listener);
    }
  }

  @override
  void dispose() {
    for (final image in _images.values) {
      image.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_images.length < widget.parts.length) return const SizedBox.expand();
    return RepaintBoundary(child: CustomPaint(size: Size.infinite, painter: widget.painter(_images)));
  }
}

class _LanternScene extends CustomPainter {
  final _Scenery art;
  final _Cut? cut;
  final double t;
  final ui.Image fox, props, ground, bound;
  final ui.Image? twig;
  const _LanternScene(this.art, this.cut, this.t, this.fox, this.props, this.ground, this.bound, this.twig);

  @override
  bool shouldRepaint(_LanternScene old) => old.t != t || old.cut != cut || art.shouldRepaint(old.art);

  @override
  void paint(Canvas c, Size size) {
    final height = size.height - art.bottomInset;
    final scale = math.min(1.58, math.min(size.width / 390, height / 440));
    if (scale <= 0) return;
    c.save();
    c.clipRect(Offset.zero & size);
    c.translate(0, height);
    c.scale(scale);
    final w = size.width / scale;
    final ink = _LanternArt(art, c, twig);
    final rail = isDesktop ? (size.width >= 1060 ? 212 : 76) : (size.width >= 900 ? 160 : 76);
    final left = art.bottomInset == 0 ? math.min(w * .23, rail / scale) : 0.0;
    final span = w - left;
    final wide = span > 600;
    final dark = art.dark;
    final a = cut?.a ?? art.ornament, b = cut?.b ?? a;
    final moving = t > 0 && t < 1;
    final entering = moving && cut == _Cut.homeLibrary;
    final leaving = moving && cut == _Cut.settingsHome;
    final binding = moving && cut == _Cut.librarySettings;
    final painting = moving && cut == _Cut.homeFootprints;
    final writing = moving && cut == _Cut.libraryFootprints;
    final wrapping = moving && cut == _Cut.footprintsSettings;
    final p = writing ? _beat(t, .34, .72) : _beat(t, .18, .8);
    final arc = 4 * p * (1 - p);
    double weight(Ornament page) => a == page
        ? 1 - p
        : b == page
        ? p
        : 0;
    final grove = weight(Ornament.home), library = weight(Ornament.library);
    final scroll = weight(Ornament.footprints), lamp = weight(Ornament.settings);

    void draw(ui.Image sheet, Rect src, Offset center, double width, {double opacity = 1, Color? tint, Color? modulate}) {
      if (opacity <= 0 || width <= 0) return;
      final paint = Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Colors.white.withValues(alpha: opacity);
      if (sheet == fox && dark) modulate ??= const Color(0xffffe6c6);
      if (modulate != null) paint.colorFilter = ColorFilter.mode(modulate, BlendMode.modulate);
      if (tint != null) paint.colorFilter = ColorFilter.mode(tint, BlendMode.srcIn);
      c.drawImageRect(sheet, src, Rect.fromCenter(center: center, width: width, height: width / src.size.aspectRatio), paint);
    }

    // 四个镜头的取景框均为图集的原始像素坐标，尾尖在轮廓内留有空隙。
    const sleeping = _lyingFox;
    const painted = _inkFox, flying = _runningFox;
    const pavilion = Rect.fromLTRB(0, 0, 627, 617), shelf = Rect.fromLTRB(738, 0, 1190, 618);
    const paper = _handscroll, bronze = _brassLamp;
    final shade = Color(dark ? 0xff061b19 : 0xff213329);
    final floor = art.bottomInset / scale;
    void shadow(double x, double y, double width, double opacity) {
      c.save();
      c.translate(x, y);
      c.scale(1, .16);
      art._glow(c, Offset.zero, width, Colors.black.withValues(alpha: opacity));
      c.restore();
    }

    // 竹林、书窗和灯影共用一层薄雾。远处的竹枝比近景移动得慢。
    final wash = Rect.fromLTRB(0, -355, w, floor);
    c.drawRect(
      wash,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [shade.withAlpha(0), shade.withAlpha(dark ? 76 : 37), shade.withAlpha(dark ? 188 : 92)],
        ).createShader(wash),
    );
    final edge = math.min(span * .26, 165.0);
    final x = left + edge;
    final right = w - edge;
    for (final side in [false, true]) {
      c.save();
      c.translate(side ? w + arc * 17 : -arc * 17, 0);
      if (side) c.scale(-1, 1);
      ink.grove(side ? .38 : .68);
      c.restore();
    }

    final sleepingX = w - math.min(155.0, span * .39);
    final paperX = wide ? right - 82 : left + span * .50;
    final lampX = wide ? right + 23 : left + span * .65;
    const lampY = -146.0;
    final seat = Offset(x - 9, -105);
    final bed = Offset(sleepingX, wide ? -106 : -87);
    final inkFox = Offset(paperX + 32, wide ? -192 : -121);
    final lightFox = Offset(lampX - 6, lampY + 26);
    final porch = Offset(w - math.min(span * .35, 235.0), wide ? -177 : -146);
    final lantern = Offset(lampX, lampY);
    final bounce = entering ? math.sin(_beat(t, .68, .99) * math.pi * 2) * (1 - _beat(t, .77, .99)) : 0.0;
    final ledge = bed + Offset(0, 5 * bounce);
    if (grove > 0) {
      final dest = porch + Offset(35 * (1 - grove), 12 * (1 - grove));
      draw(
        props,
        pavilion,
        dest,
        wide ? 320 : 237,
        opacity: grove * (dark ? .64 : .86),
        modulate: painting ? Color.lerp(Colors.white, const Color(0xff423326), _beat(t, .065, .39)) : null,
      );
      if (dark) {
        draw(props, pavilion, dest, wide ? 320 : 237, tint: shade, opacity: .33 * grove);
        art._glow(c, dest + const Offset(10, 11), 64, const Color(0xffffb545).withValues(alpha: .57 * grove));
      }
      // 苔石顶面始终对齐狐爪。下沿延伸到导航栏下，避免安全区出现断层。
      final landWidth = math.max(421.0, w);
      final bottom = -52 + 30 * (1 - grove);
      final full = Rect.fromLTWH(0, 0, ground.width.toDouble(), ground.height.toDouble());
      final terrain = Rect.fromLTRB(
        (w - landWidth) / 2,
        bottom - landWidth * .455,
        (w + landWidth) / 2,
        bottom + landWidth * .212,
      );
      // 苔岸的两节竹竿向上接入雾层。
      for (final dx in [.065, .112]) {
        final root = Offset(terrain.left + landWidth * dx, terrain.top + 2);
        final tip = root + Offset(landWidth * .075, -landWidth * .26);
        c.drawLine(
          root,
          tip,
          Paint()
            ..strokeWidth = landWidth * .023
            ..shader = ui.Gradient.linear(root, tip, [
              Color(dark ? 0xff273221 : 0xff515538).withValues(alpha: .68 * grove),
              shade.withAlpha(0),
            ]),
        );
        for (int j = 0; j < 3; j++) {
          final joint = Offset.lerp(root, tip, .09 + j * .31)!;
          final edge = Offset(landWidth * .014, landWidth * .004);
          c.drawLine(joint - edge, joint + edge, ink.line(ink.gold, (.8 - j * .28) * grove, 1.6));
        }
        ink.branch(Offset.lerp(root, tip, dx < .1 ? .39 : .07)!, dx < .1 ? .72 : .54, dx < .1 ? -.36 : .63, alpha: .72 * grove);
      }
      final base = Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Colors.white.withValues(alpha: grove);
      if (dark) base.colorFilter = const ColorFilter.mode(Color(0xff747e70), BlendMode.modulate);
      final join = terrain.top + terrain.height * .78;
      c.drawImageRect(
        ground,
        Rect.fromLTRB(0, 0, full.right, full.height * .78),
        Rect.fromLTRB(terrain.left, terrain.top, terrain.right, join),
        base,
      );
      c.drawImageRect(
        ground,
        Rect.fromLTRB(0, full.height * .78, full.right, full.bottom),
        Rect.fromLTRB(terrain.left, join, terrain.right, math.max(terrain.bottom, floor + 1)),
        base,
      );
      ink.branch(Offset(w + 14, -165), -.56, -.27, alpha: grove);
    }
    // 书案叠在尾巴后面，爪下留出书脊，避免睡狐悬空。
    final desk = library + lamp;
    if (desk > 0) {
      for (final i in [0.0, 9.0, 30.0]) {
        final pos = ui.lerpDouble(left + 53 + i, w - 18 - i, lamp / desk)!;
        final rect = Rect.fromLTWH(pos, -352, i == 0 ? 7 : 2, 340);
        c.drawRect(
          rect,
          Paint()
            ..shader = ui.Gradient.linear(rect.topLeft, rect.bottomLeft, [
              ink.gold.withAlpha(0),
              ink.gold.withValues(alpha: .42 * desk),
            ]),
        );
      }
      final board = Rect.fromLTRB(0, -36 * desk, w, floor + 1);
      c.drawRect(
        board,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              for (final col in [0xffbb844c, 0xff5b3726, 0xff311e16, 0xff70442e])
                Color(col).withValues(alpha: desk * (dark ? .7 : .84)),
            ],
            stops: const [0, .16, .22, 1],
          ).createShader(board),
      );
      c.drawLine(board.topLeft, board.topRight, ink.line(ink.gold, .82 * desk, 1.4));
    }
    if (entering && arc > 0) _shelves(ink, left, arc, p);
    if (leaving && arc > 0) _project(ink, lantern, seat, arc);
    if (library > 0) {
      final sx = left + 65 - 148 * (1 - library);
      draw(props, shelf, Offset(sx, -132), 196, opacity: library);
      if (wide) ink.branch(Offset(left + 180, -34), 1.14, -.78, alpha: library * .67);
      final start = sleepingX - (wide ? 115 : 96);
      shadow(sleepingX - 39, -38, 118, library * .53);
      for (var i = 0; i < 4; i++) {
        final rect = Rect.fromLTWH(
          start + (i % 2) * 6 + (entering ? (1 - _beat(t, .24 + .044 * (3 - i), .68 - .032 * i)) * (i.isEven ? 68 : -47) : 0),
          -36 +
              5 * bounce * (1 - i / 4) -
              library * ((wide ? 91 : 72) - i * (wide ? 23 : 18)) +
              (writing ? (1 - library) * (53 - i * 17) : 0),
          wide ? 154 : 137,
          wide ? 22 : 18,
        );
        c.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(3)),
          ink.fill(i.isEven ? const Color(0xff273442) : const Color(0xff4e3026), library),
        );
        c.drawRect(Rect.fromLTWH(rect.left + 4, rect.top + 2, 102, 15), ink.fill(const Color(0xffe3cca3), library));
        for (int j = 1; j < 5; j++) {
          c.drawLine(
            rect.topLeft + Offset(4, j * 3.5),
            rect.topLeft + Offset(106, j * 3.5),
            ink.line(shade, .43 * library, .56),
          );
        }
        c.drawRect(Rect.fromLTWH(rect.right - 29, rect.top + 1, 2, 17), ink.fill(ink.gold, library));
      }
    }

    final scrollCenter = Offset(paperX, wide ? -182 : -121);
    if (painting) {
      _sit(c, seat + Offset(0, -19 * _beat(t, .18, .53)), t, 1 - _beat(t, .32, .57), ink: true);
      _landscapeScroll(ink, porch, scrollCenter, inkFox, wide);
    } else if (writing) {
      _writeScroll(ink, bed, scrollCenter, inkFox, wide);
    } else if (wrapping) {
      shadow(lampX, -25, 125, .64 * lamp);
      _wrapLamp(ink, scrollCenter, inkFox, Offset(lampX, lampY), wide);
    } else if (scroll + library > 0) {
      final center = Offset.lerp(Offset(sleepingX - 80, -43), scrollCenter, scroll)!;
      final width = 132 + scroll * (wide ? 254 : 148);
      final open = 1 - .73 * arc;
      final bounds = Rect.fromCenter(center: Offset.zero, width: width * open, height: width / paper.size.aspectRatio);
      c.save();
      c.translate(center.dx, center.dy);
      c.rotate(-.07 - .20 * scroll);
      final opacity = scroll + library;
      shadow(0, bounds.bottom - 14, width * .57, .45 * opacity);
      final roll = width * .11;
      c.save();
      c.clipRect(Rect.fromCenter(center: Offset.zero, width: bounds.width - roll, height: bounds.height));
      draw(props, paper, Offset.zero, width, opacity: opacity);
      c.restore();
      for (final sign in [-1, 1]) {
        final x = sign < 0 ? paper.left : paper.right - 67;
        draw(
          props,
          Rect.fromLTWH(x, paper.top, 67, paper.height),
          Offset(sign * (bounds.width - roll) / 2, 0),
          roll,
          opacity: opacity,
        );
      }
      for (int i = 0; i < 4; i++) {
        final f = _beat(scroll, .14 + i * .13, .43 + i * .13);
        if (f > 0 && bounds.width / 2 - roll > 22 + i * 22) {
          ink.paw(Offset(17 + i * 22.0, 52 - (i % 2) * 9), f * .81, .82);
        }
      }
      c.restore();
    }
    if (binding) {
      _onBooks(c, bed, wide ? 231 : 190, t, 1 - _beat(t, .22, .44));
      _leaves(ink, bed + const Offset(20, 0), lantern);
    }
    if (!wrapping && lamp > 0) {
      final fromShelf = cut == _Cut.librarySettings;
      final start = fromShelf ? Offset(left + 134, -196) : Offset(w - 47, -98);
      final center = Offset.lerp(start, lantern, lamp)!;
      final spin = leaving
          ? _beat(t, .04, .31)
          : binding
          ? 1 - _beat(t, .49, .94)
          : 0.0;
      shadow(lampX, -25, 125, .64 * lamp);
      art._glow(c, center, 172, ink.gold.withValues(alpha: (dark ? .43 : .29) * lamp));
      final k = leaving
          ? .31 + .69 * lamp
          : binding
          ? .55 + .45 * lamp
          : 1.0;
      c.save();
      c.translate(center.dx, center.dy);
      c.scale(k);
      c.translate(-center.dx, -center.dy);
      final shadeAlpha = binding ? _beat(t, .51, .78) : _beat(lamp, .12, .72);
      draw(props, bronze, center, 128, opacity: shadeAlpha);
      // 罩内图案随灯纸转动，铜架与底座保持固定。
      c.save();
      c.clipRect(Rect.fromCenter(center: center + const Offset(-3, 0), width: 93, height: 115));
      final hut = center + Offset(4 - 64 * spin, -10);
      ink.pavilion(hut, lamp * shadeAlpha * .88);
      draw(
        fox,
        flying,
        center + Offset(-5 + 92 * spin, 27),
        87,
        opacity: shadeAlpha * _beat(lamp, .55, .97),
        tint: const Color(0xff351a0b),
      );
      c.restore();
      c.restore();
    }
    if (grove > 0) {
      ink.light(Offset(w - 47 - 41 * (1 - grove), -98 - 66 * (1 - grove)), .86, .18 * arc, alpha: grove);
    }

    // 起跳、腾空和落地独立于布景淡入；书卷和灯影的分镜自行绘制狐狸。
    final jump = entering || leaving;
    final time = ((t - .24) / .45).clamp(0.0, 1.0);
    final travel = _weight(.19, .74, t);
    final air = 4 * time * (1 - time);
    final point = switch (cut) {
      _Cut.homeLibrary => Offset.lerp(seat + const Offset(19, -8), ledge - const Offset(43, 77), travel)! - Offset(0, air * 91),
      _Cut.settingsHome => Offset.lerp(lightFox, seat + const Offset(24, -16), travel)! - Offset(0, air * 124),
      _Cut.libraryFootprints => Offset.lerp(bed, inkFox, p)! + Offset(36 * arc, -48 * arc),
      _Cut.footprintsSettings => Offset.lerp(inkFox, lightFox, p)! - Offset(0, 16 * arc),
      _Cut.librarySettings => Offset.lerp(bed, lightFox, p)! - Offset(0, 52 * arc),
      _ => Offset.lerp(seat, inkFox, p)! - Offset(0, 52 * arc),
    };
    if (jump) {
      final contact = 1 - _beat(time, 0, .31) + _beat(time, .68, 1);
      if (entering || time > .45) shadow(point.dx, entering && time > .45 ? ledge.dy - 20 : -55, 82 - 24 * air, .58 * contact);
      _boundAcross(c, seat, point, ledge, entering, wide, time);
      _brushPast(ink, seat, entering ? t + .036 : 1 - t - .035);
      if (entering) _turnLeaf(ink, bed);
    } else {
      if (!painting && grove > 0) {
        shadow(seat.dx, -55, 74, .79 * grove);
        draw(fox, _seatedFox, seat, 119, opacity: grove);
      }
      if (!writing && !binding && library > 0) draw(fox, sleeping, bed, wide ? 231 : 190, opacity: library);
      if (!writing && !wrapping && !painting && scroll > 0) draw(fox, painted, inkFox, wide ? 178 : 136, opacity: scroll);
    }
    for (var i = 0; i < 16; i++) {
      final seed = i * 3.71;
      final rest = Offset(((i * .618) % 1) * w, -28 - 196 * (.5 + .5 * math.cos(seed)));
      final spark = Offset.lerp(rest, point + Offset.fromDirection(seed + t * 3, 35 + i * 3.0), arc)!;
      ink.spark(spark, .52 + .43 * math.cos(seed + arc * 4));
    }
    c.restore();
  }
}

class _LanternArt {
  final _Scenery art;
  final Canvas c;
  final ui.Image? twigImage;
  const _LanternArt(this.art, this.c, [this.twigImage]);

  // 首页每帧复用同一簇竹叶。四倍采样覆盖近枝放大，贴图约 1 MiB。
  static const _twigBounds = Rect.fromLTWH(-12, -40, 204, 80);

  static ui.Image bakeTwig(_Scenery art) {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(4)..translate(-_twigBounds.left, -_twigBounds.top);
    _LanternArt(art, canvas).branch(Offset.zero, 1, 0);
    final picture = recorder.endRecording();
    final image = picture.toImageSync((_twigBounds.width * 4).round(), (_twigBounds.height * 4).round());
    picture.dispose();
    return image;
  }
  Color get gold => Color(art.dark ? 0xffffc26b : 0xffb3701b);
  Color get green => Color(art.dark ? 0xff90b599 : 0xff304f38);
  Paint fill(Color color, [double a = 1]) => Paint()..color = color.withValues(alpha: a);
  Paint line(Color color, double a, double w) => fill(color, a)
    ..strokeWidth = w
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

  void spark(Offset p, double a) {
    art._glow(c, p, 9, gold.withValues(alpha: .54 * a));
    c.drawCircle(p, 1.5, fill(art.dark ? const Color(0xffffe7a8) : gold, a));
  }

  void branch(Offset p, double k, double angle, {double alpha = 1}) {
    c.save();
    c.translate(p.dx, p.dy);
    c.rotate(angle);
    c.scale(k);
    if (twigImage case final sprite?) {
      c.drawImageRect(
        sprite, Offset.zero & Size(sprite.width.toDouble(), sprite.height.toDouble()), _twigBounds,
        Paint()..filterQuality = FilterQuality.medium..color = Colors.white.withValues(alpha: alpha),
      );
      c.restore();
      return;
    }
    final twig = Path()
      ..moveTo(-8, 0)
      ..quadraticBezierTo(61, -22, 151, 8);
    c.drawPath(twig, line(green, .84 * alpha, 2));
    for (int i = 0; i < 6; i++) {
      final x = 19 + i * 22.0;
      final y = -9 + (x - 55) * (x - 55) * .0019;
      final sign = i.isEven ? 1 : -1;
      c.save();
      c.translate(x, y);
      c.rotate(sign * (.27 + .2 * math.sin(i)));
      c.drawLine(Offset.zero, const Offset(39, 0), line(green, .83 * alpha, 1));
      for (int j = 0; j < 5; j++) {
        c.save();
        c.translate(8 * j.toDouble(), 0);
        c.rotate((j.isEven ? 1 : -1) * (.24 + .19 * (4 - j)));
        final len = 24 + 15 * math.cos(i + j * .7);
        final leaf = Path()
          ..moveTo(0, 0)
          ..quadraticBezierTo(len * .56, -7, len, 4)
          ..quadraticBezierTo(len * .32, 1, 0, 0);
        c.drawPath(leaf, fill(j == 2 ? gold : green, alpha * (.62 + .06 * j)));
        c.drawLine(Offset.zero, Offset(len * .7, .4), line(const Color(0xffffdd8c), alpha * .58, .48));
        c.restore();
      }
      c.restore();
    }
    c.restore();
  }

  void grove(double alpha) {
    for (int i = 0; i < 5; i++) {
      final x = i * 23.0 - 17;
      final dx = 28 * math.sin(i * 3.7);
      final foot = Offset(x, 100);
      final top = Offset(x + dx, -290 - 32 * math.sin(i * 1.1));
      final shader = ui.Gradient.linear(foot, top, [
        green.withValues(alpha: alpha * (.68 - .11 * i)),
        green.withValues(alpha: 0),
      ]);
      c.drawLine(
        foot,
        top,
        Paint()
          ..shader = shader
          ..strokeWidth = 13 - i * 2.3,
      );
      for (int j = 1; j < 6; j++) {
        final p = Offset.lerp(foot, top, j / 6)!;
        c.drawLine(
          p - Offset(8 - i * 1.1, 0),
          p + Offset(8 - i * 1.1, 0),
          Paint()
            ..shader = shader
            ..strokeWidth = 2,
        );
      }
    }
    branch(const Offset(-7, -159), .89, .25, alpha: alpha * .68);
    branch(const Offset(12, -232), .72, -.39, alpha: alpha * .44);
  }

  void light(Offset p, double k, double angle, {double alpha = 1}) {
    if (k <= 0 || alpha <= 0) return;
    c.save();
    c.translate(p.dx, p.dy);
    c.scale(k);
    c.rotate(angle);
    final brass = Color(art.dark ? 0xffd6984a : 0xff613716);
    final trim = line(brass, alpha, 1.6);
    c.drawLine(const Offset(0, -63), const Offset(0, -26), trim);
    art._glow(c, Offset.zero, 68, const Color(0xffffb32e).withValues(alpha: alpha * .54));
    final lamp = Path()
      ..moveTo(0, -26)
      ..lineTo(21, -18)
      ..lineTo(21, 19)
      ..lineTo(0, 26)
      ..lineTo(-21, 19)
      ..lineTo(-21, -18)
      ..close();
    c.drawPath(
      lamp,
      Paint()
        ..shader = ui.Gradient.radial(Offset.zero, 32, [
          const Color(0xfffffbd1).withValues(alpha: alpha),
          const Color(0xffed992e).withValues(alpha: alpha),
        ]),
    );
    c.drawPath(lamp, trim);
    for (final d in [-1, 1]) {
      c.drawLine(Offset(d * 11.0, -22), Offset(d * 11.0, 22), line(brass, alpha, .9));
      c.drawLine(Offset(d * 21.0, -18), const Offset(0, -14), trim);
      c.drawLine(Offset(d * 21.0, 19), const Offset(0, 15), trim);
    }
    c.drawLine(const Offset(-9, 6), const Offset(8, -6), line(brass, alpha * .62, 1.1));
    for (int i = 0; i < 3; i++) {
      c.drawOval(Rect.fromLTWH(-6 + i * 4.0, -6 + i % 2 * 7, 3, 7), fill(brass, alpha * .58));
    }
    final silk = fill(const Color(0xffbd3923), alpha);
    c.drawCircle(const Offset(0, 29), 3.7, silk);
    c.drawPath(
      Path()
        ..moveTo(0, 31)
        ..lineTo(-4, 54)
        ..lineTo(4, 54)
        ..close(),
      silk,
    );
    c.drawCircle(const Offset(0, 34), 2, fill(gold, alpha));
    c.restore();
  }

  void pavilion(Offset center, double alpha) {
    c.save();
    c.translate(center.dx, center.dy);
    final bronze = const Color(0xff543014);
    final brush = fill(bronze, alpha);
    c.drawPath(
      Path()
        ..moveTo(-30, -12)
        ..quadraticBezierTo(-16, -6, 0, -24)
        ..quadraticBezierTo(16, -6, 30, -12)
        ..lineTo(22, -5)
        ..lineTo(-22, -5)
        ..close(),
      brush,
    );
    for (final x in [-19.0, -11.0, 11.0, 19.0]) {
      c.drawLine(Offset(x, -6), Offset(x, 12), line(bronze, alpha, 2.3));
    }
    c.drawRect(const Rect.fromLTWH(-23, 8, 46, 3), brush);
    c.drawLine(const Offset(-20, 2), const Offset(20, 2), line(bronze, alpha, 1.2));
    c.restore();
  }

  void paw(Offset p, double k, double angle) {
    c.save();
    c.translate(p.dx, p.dy);
    c.rotate(angle);
    c.scale(k);
    final ink = fill(gold);
    c.drawOval(const Rect.fromLTWH(-5, -2, 10, 7), ink);
    for (int i = 0; i < 4; i++) {
      c.drawOval(Rect.fromCenter(center: Offset(i * 4 - 6.0, i == 0 || i == 3 ? -3 : -6), width: 3.4, height: 4.7), ink);
    }
    c.restore();
  }

  void canopy(double w, Ornament page) {
    final indoors = page == Ornament.library || page == Ornament.settings;
    if (indoors) {
      for (final y in [4.0, 10.0, 17.0]) {
        c.drawLine(Offset(0, y), Offset(w, y), line(gold, .76, y == 10 ? 5 : 1));
      }
      for (int i = 0; i < 4; i++) {
        final x = w - 14 - i * 14;
        c.drawPath(
          Path()
            ..moveTo(x, 0)
            ..lineTo(x, 87 - i * 16)
            ..lineTo(w, 87 - i * 16),
          line(green, .64, 3),
        );
      }
      if (page == Ornament.library) {
        c.drawLine(Offset(w - 77, 10), Offset(w - 77, 48), line(gold, .92, 1.4));
        c.drawOval(Rect.fromCenter(center: Offset(w - 77, 58), width: 19, height: 24), fill(gold, .94));
        c.drawLine(Offset(w - 77, 70), Offset(w - 77, 96), line(gold, .8, 1.6));
      }
    }
    if (page == Ornament.footprints) {
      for (var i = 0; i < 4; i++) {
        paw(Offset(23 + i * 23.0, 57 - i * 12.0 + 7 * (i % 2)), .8, 1.04);
      }
    } else {
      branch(const Offset(-14, 10), 1.22, .34);
      branch(const Offset(-8, 14), .87, .98, alpha: .68);
    }
    if (!indoors) {
      c.translate(w, 0);
      c.scale(-1, 1);
      branch(const Offset(-6, 2), .81, .6);
    }
  }

  void trim(Size size) {
    final w = size.width, h = size.height;
    switch (art.scene) {
      case _Scene.cover:
        final r = art.cover!;
        branch(r.bottomRight + const Offset(16, 9), -.56, .24);
        light(r.bottomRight + const Offset(6, -17), .43, .06);
      case _Scene.banner || _Scene.caption:
        branch(Offset(0, h), math.min(h / 178, w / 260), -.28);
        light(Offset(w * .78, h * .5), math.min(h / 117, w / 115), -.1);
      case _Scene.tab:
        tab(size, wide: true, settled: _weight(.35, 1, art.arrival));
        if (art.arrival < 1) {
          firefly(Offset(14 + (w - 28) * art.arrival, 7), math.sin(math.pi * art.arrival));
        }
      case _Scene.navigation:
        c.drawRRect(
          RRect.fromRectAndRadius((Offset.zero & size).deflate(.7), Radius.circular(h / 2)),
          line(art.dark ? const Color(0xffe3d4a4) : Colors.white, .74, 1),
        );
      case _Scene.button:
        branch(Offset(w, h), -math.min(.46, w / 170), .47, alpha: .64);
      case _Scene.panel || _Scene.sidebar:
        branch(Offset(0, h), 1.1, -.85, alpha: .49);
        light(Offset(w - 31, h - 60), .71, .06, alpha: .53);
      case _Scene.mark:
        light(Offset(w * .5, h * .49), math.min(h / 112, w / 56), 0);
      case _Scene.card:
        // 只沿下缘落笔，避开列表右侧的箭头和进度值。
        final k = math.min(.36, math.min(h / 220, w / 470));
        branch(Offset(w, h - 1), -k, .12, alpha: .36);
        if (art.ornament == Ornament.history || art.ornament == Ornament.calendar) {
          c.save();
          c.translate(w - 16, h - 9);
          c.rotate(-.31);
          c.drawOval(const Rect.fromLTWH(-4,-1,8,3), fill(gold,.55));
          c.restore();
        }
      case _Scene.settings || _Scene.page:
        final accent = math.min(.64, math.min(h / 174, w / 340));
        branch(Offset(w, h), -accent, .38, alpha: .24);
        if (art.ornament.index.isEven) {
          paw(Offset(w - 15, h - 12), .72, .42);
        } else {
          light(Offset(w - 15, h - 17), .26, -.1, alpha: .65);
        }
    }
  }
}
