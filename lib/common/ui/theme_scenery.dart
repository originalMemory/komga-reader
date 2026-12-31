part of 'landscape.dart';

class BannerArt extends StatelessWidget {
  final BookTheme style;
  final Widget child;

  final Ornament ornament;

  const BannerArt({super.key, required this.style, required this.child, this.ornament = Ornament.home});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.brightnessOf(context) == Brightness.dark;
    return ColoredBox(
      color: switch (style) {
        BookTheme.plain => Theme.of(context).colorScheme.surfaceContainerLow,
        BookTheme.lantern => Color(dark ? 0xff263d33 : 0xffe7e4c9),
        BookTheme.seasons => Color(dark ? 0xff44352b : 0xfff8dfb1),
        BookTheme.folio => Color(dark ? 0xff50342b : 0xfff0d4ac),
        BookTheme.tide => Color(dark ? 0xff183652 : 0xffc9e7f7),
        BookTheme.jade => Color(dark ? 0xb3203448 : 0x99e1f1eb),
        BookTheme.orrery => Color(dark ? 0xff30294f : 0xffe5dff6),
        BookTheme.petal => Color(dark ? 0xff4c2b40 : 0xffffdee5),
      },
      child: CustomPaint(
        painter: style == BookTheme.jade ? _Lake(dark) : _Scenery(style, dark, _Scene.banner, ornament: ornament),
        child: child,
      ),
    );
  }
}

CustomPainter sidebarDecoration(BuildContext context) =>
    _Scenery(BookTheme.of(context), Theme.brightnessOf(context) == Brightness.dark, _Scene.sidebar);

CustomPainter? cardAccent(BuildContext context, Ornament? ornament) => ornament == null
    ? null
    : _Scenery(BookTheme.of(context), Theme.brightnessOf(context) == Brightness.dark, _Scene.card, ornament: ornament);

CustomPainter tabAccent(BuildContext context, Ornament ornament, {double arrival = 1}) =>
    _Scenery(BookTheme.of(context), Theme.brightnessOf(context) == Brightness.dark, _Scene.tab, ornament: ornament, arrival: arrival);

CustomPainter settingsAccent(BuildContext context, Ornament ornament) =>
    _Scenery(BookTheme.of(context), Theme.brightnessOf(context) == Brightness.dark, _Scene.settings, ornament: ornament);

class ThemeMark extends StatelessWidget {
  final Ornament ornament;
  final Size size;
  final bool search;
  const ThemeMark(this.ornament, {super.key, required this.size, this.search = false});

  @override
  Widget build(BuildContext context) {
    final theme = BookTheme.of(context);
    if (theme == BookTheme.plain) {
      if (ornament == Ornament.empty) {
        return Icon(search ? Icons.search_off_rounded : Icons.menu_book_outlined, size: 40, color: Theme.of(context).colorScheme.primary);
      }
      return const SizedBox.shrink();
    }
    final art = _Scenery(theme, Theme.brightnessOf(context) == Brightness.dark, _Scene.mark, ornament: ornament);
    if (theme == BookTheme.lantern && ornament == Ornament.empty) {
      return SizedBox(width: math.max(size.width, size.height * 2.56), height: size.height, child: _EmptyFox(art, search));
    }
    if (theme == BookTheme.lantern && ornament != Ornament.loading) return _LanternSeal(ornament, size);
    return CustomPaint(size: size, painter: art);
  }
}

double _beat(double t, double start, double end) => Curves.easeInOut.transform(((t - start) / (end - start)).clamp(0, 1));

// 远景含大面积透明区域。旧景托底，新景连同纸色一起显现，避免中途露白或收尾残影。
List<Widget> _crossfadeScene(_Scenery art, double t, Widget from, Widget to, [_Cut? cut]) {
  // 上一段的终点可能是下一段的起点。两端保持相同的父层结构，按场景复用快照。
  Widget room(Ornament? page, double opacity, Widget child) => Opacity(
    key: ValueKey((_HomeLayer.room, page)),
    opacity: opacity,
    child: DecoratedBox(
      decoration: opacity == 1 ? const BoxDecoration() : _pagePaper(art.style, art.dark),
      child: child,
    ),
  );
  return [
    if (t < 1) cut == null ? from : room(cut.a, 1, from),
    if (t > 0) room(cut?.b, t, to),
  ];
}

enum _Cut {
  homeLibrary(Ornament.home, Ornament.library, 920, 1000, 1000, 890, 960, 980),
  libraryFootprints(Ornament.library, Ornament.footprints, 820, 900, 880, 810, 910, 960),
  footprintsSettings(Ornament.footprints, Ornament.settings, 900, 850, 900, 840, 870, 920),
  settingsHome(Ornament.settings, Ornament.home, 850, 900, 920, 860, 990, 990),
  homeFootprints(Ornament.home, Ornament.footprints, 780, 800, 850, 830, 920, 940),
  librarySettings(Ornament.library, Ornament.settings, 850, 950, 950, 900, 880, 900);

  final Ornament a, b;
  final int folioMs, tideMs, orreryMs, petalMs, jadeMs, lanternMs;
  const _Cut(this.a, this.b, this.folioMs, this.tideMs, this.orreryMs, this.petalMs, this.jadeMs, this.lanternMs);
  static _Cut between(Ornament a, Ornament b) => values.firstWhere((c) => c.includes(a) && c.includes(b));

  Duration duration(BookTheme theme) => Duration(
    milliseconds: switch (theme) {
      BookTheme.plain => 560,
      BookTheme.orrery => orreryMs,
      BookTheme.petal => petalMs,
      BookTheme.tide => tideMs,
      BookTheme.jade => jadeMs,
      BookTheme.folio => folioMs,
      BookTheme.lantern => lanternMs,
      BookTheme.seasons => 1000,
    },
  );

  bool includes(Ornament scene) => scene == a || scene == b;
  double end(Ornament scene) => scene == b ? 1 : 0;
}

Duration homeTransitionDuration(BookTheme style, Ornament source, Ornament target) =>
    _Cut.between(source, target).duration(style);

enum _HomeLayer { room, objects }

class _HomeBackdrop extends StatefulWidget {
  static const scenes = [Ornament.home, Ornament.library, Ornament.footprints, Ornament.settings];
  final _Scenery art;
  const _HomeBackdrop(this.art, {super.key});

  @override
  State<_HomeBackdrop> createState() => _HomeBackdropState();
}

class _HomeBackdropState extends State<_HomeBackdrop> with SingleTickerProviderStateMixin {
  late final _motion = AnimationController(vsync: this);
  late final _sprites = widget.art.style == BookTheme.seasons ? _PondSprites() : null;
  _BridgeFlowers? _flowers;
  _Cut? _cut;
  bool _fromFirst = true;

  @override
  void didUpdateWidget(_HomeBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.art.ornament != widget.art.ornament) _move(oldWidget.art.ornament);
  }

  void _move(Ornament source) {
    final target = widget.art.ornament;
    final active = _cut;
    if (active != null && _motion.isAnimating) {
      if (active.includes(target)) {
        _motion.animateTo(active.end(target));
        return;
      }
      // 第三个目标只需把当前动作收至最近的端点。后续操作会取消本次收尾。
      final nearest = _motion.value < .5 ? active.a : active.b;
      _motion.animateTo(active.end(nearest), duration: const Duration(milliseconds: 95)).then((_) {
        if (mounted) setState(() => _move(nearest));
      });
      return;
    }
    final cut = _Cut.between(source, target);
    // 中途改选第三页时可能直接接上下一段，跳过停留画面。
    _sprites?.clear();
    _cut = cut;
    // 四时的飞鸟和游鱼按出发方向选轨迹，途中改选仍沿当前轨迹收尾。
    _fromFirst = source == cut.a;
    _motion.duration = cut.duration(widget.art.style);
    _motion.value = cut.end(source);
    _motion.animateTo(cut.end(target));
  }

  @override
  void dispose() {
    _sprites?.clear();
    _flowers?.image?.dispose();
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final art = widget.art;
    if (art.style == BookTheme.petal) {
      final ratio = MediaQuery.devicePixelRatioOf(context) * math.min(1.6, MediaQuery.sizeOf(context).width / 390) * 1.12;
      if (_flowers?.ratio != ratio || _flowers?.dark != art.dark) {
        _flowers?.image?.dispose();
        _flowers = _BridgeFlowers(ratio, art.dark);
      }
    }
    // 直接停在分镜端点，切换时保留远近景或幽灯的角色与道具。
    final layered = art.style == BookTheme.jade || art.style == BookTheme.petal || art.style == BookTheme.lantern;
    final cut = _cut ?? (layered ? _Cut.values.firstWhere((c) => c.includes(art.ornament)) : null);
    Widget layer(Ornament scene, _HomeLayer depth) {
      final paint = _Scenery(art.style, art.dark, _Scene.page, ornament: scene, bottomInset: art.bottomInset, layer: depth);
      final child = CustomPaint(painter: paint);
      if (!layered) return RepaintBoundary(child: child);
      // 山水和花笺的远近景从底边向上绘制，最高的渐变到 316。顶景单独合成。
      // 只裁快照，保留画笔尺寸和外层变换的锚点。裁切起点对齐物理像素。
      return LayoutBuilder(
        builder: (context, bounds) {
          final size = bounds.biggest;
          final ratio = MediaQuery.devicePixelRatioOf(context);
          final scale = art.homeScale(size);
          final height = art.bottomInset + 328 * scale;
          final top = (math.max(0.0, size.height - height) * ratio).floor() / ratio;
          return Padding(
            // 短窗口只改高度时，裁后像素尺寸可能不变，但画笔的缩放已变。
            key: ValueKey(scale),
            padding: EdgeInsets.only(top: top),
            child: paint.snapshot(
              OverflowBox(alignment: Alignment.bottomCenter, minHeight: size.height, maxHeight: size.height, child: child),
            ),
          );
        },
      );
    }

    Widget still() {
      _sprites?.clear();
      if (art.style == BookTheme.seasons) return _pondStage(art, art.ornament, art.ornament, 1, _Scenery._fixed);
      return art.snapshot(_stillScene(art));
    }

    // 初次切换也保持同一层级，让四时沿用停留时生成的底图快照。
    if (cut == null) return AnimatedBuilder(animation: _motion, builder: (_, _) => still());
    final a = layer(cut.a, _HomeLayer.room), b = layer(cut.b, _HomeLayer.room);
    final frontA = layer(cut.a, _HomeLayer.objects), frontB = layer(cut.b, _HomeLayer.objects);
    final ratio = _sprites == null ? 1.0 : MediaQuery.devicePixelRatioOf(context);

    return AnimatedBuilder(
      animation: _motion,
      builder: (_, _) {
        final t = _cut == null ? cut.end(art.ornament) : _motion.value;
        if (!layered && !_motion.isAnimating && (t == 0 || t == 1) && art.ornament == (t == 0 ? cut.a : cut.b)) {
          return still();
        }
        final stage = switch (art.style) {
          BookTheme.seasons =>
            _fromFirst
                ? _pondStage(art, cut.a, cut.b, t, _Scenery._fixed, _sprites, ratio)
                : _pondStage(art, cut.b, cut.a, 1 - t, _Scenery._fixed, _sprites, ratio),
          BookTheme.plain => const SizedBox.shrink(),
          BookTheme.lantern => _LanternStage(art, cut, t),
          BookTheme.jade => _jadeStage(art, cut, t, a, b, frontA, frontB),
          BookTheme.tide => _tideStage(art, cut, t, a, b, frontA, frontB),
          BookTheme.petal => _petalStage(art, cut, t, a, b, frontA, frontB, _flowers!),
          BookTheme.folio => _folioStage(art, cut, t, a, b, frontA, frontB),
          BookTheme.orrery => _orreryStage(art, cut, t, a, b),
        };
        return art.style == BookTheme.seasons ? stage : _withCanopy(stage, art, cut, t);
      },
    );
  }
}

enum _Scene { page, panel, sidebar, banner, button, cover, card, tab, navigation, settings, mark, caption }

// 只保留仍有页面使用的画层，同像素密度的纸纹在路由间共享。
class _StaticArt extends StatefulWidget {
  final CustomPainter painter;
  const _StaticArt(this.painter);

  @override
  State<_StaticArt> createState() => _StaticArtState();
}

typedef _ArtKey = (Object, Size, double);

class _StaticArtState extends State<_StaticArt> {
  static final _images = <_ArtKey, _ArtImage>{};
  _ArtKey? _key;

  void _release() {
    final key = _key;
    if (key == null) return;
    final layer = _images[key]!;
    layer.users--;
    if (layer.users == 0) {
      _images.remove(key);
      layer.shader?.dispose();
      layer.image?.dispose();
    }
    _key = null;
  }

  @override
  void dispose() {
    _release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final ratio = MediaQuery.devicePixelRatioOf(context);
      final painter = widget.painter;
      final size = painter is _Silk ? Size.square(512 / ratio) : bounds.biggest;
      final key = (painter is _Scenery ? painter.snapshotKey : painter, size, ratio);
      if (_key != key) {
        _release();
        if (size.isEmpty) return const SizedBox.shrink();
        final layer = _images.putIfAbsent(key, () => _ArtImage(painter, size, ratio));
        layer.users++;
        _key = key;
      }
      return CustomPaint(painter: _images[key]);
    },
  );
}

class _ArtImage extends CustomPainter {
  final CustomPainter painter;
  final Size size;
  final double ratio;
  ui.Image? image;
  ui.ImageShader? shader;
  int users = 0;

  _ArtImage(this.painter, this.size, this.ratio) {
    // 详情页起初完全透明。先提交点击后的首帧，再为淡入准备远景。
    if (painter is _Scenery) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (users > 0) image ??= _render();
      });
    }
  }

  ui.Image _render() {
    final recorder = ui.PictureRecorder();
    painter.paint(Canvas(recorder)..scale(ratio), size);
    final picture = recorder.endRecording();
    final result = picture.toImageSync((size.width * ratio).ceil(), (size.height * ratio).ceil());
    picture.dispose();
    return result;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (painter is _Silk) {
      shader ??= ui.ImageShader(
        image ??= _render(),
        TileMode.repeated,
        TileMode.repeated,
        Matrix4.diagonal3Values(1 / ratio, 1 / ratio, 1).storage,
        filterQuality: FilterQuality.low,
      );
      canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
      return;
    }
    // 和 SnapshotWidget 一样只采样实际画幅，避免将向上取整的边缘像素拉进画面。
    final paint = Paint()..filterQuality = FilterQuality.medium;
    canvas.drawImageRect(image ??= _render(), Offset.zero & (size * ratio), Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(_ArtImage old) => this != old;
}

class _Scenery extends CustomPainter {
  // 仅缓存静止的画层，缩放和淡出在快照外合成。各层的图片由 SnapshotWidget 自行持有。
  static final _fixed = SnapshotController(allowSnapshotting: true);
  Object get snapshotKey => (style, dark, ornament, bottomInset, layer);

  // 山水和花笺的底景画笔与快照共用同一缩放比例。
  double homeScale(Size size) {
    final height = style == BookTheme.jade ? 470 : 455;
    return math.min(1.6, math.min(size.width / 390, (size.height - bottomInset) / height));
  }

  Widget snapshot(Widget child) => SnapshotWidget(
    key: ValueKey(snapshotKey),
    controller: _fixed,
    autoresize: true,
    child: child,
  );

  final BookTheme style;
  final bool dark;
  final _Scene scene;
  final double bottomInset;
  final Rect? cover;
  final Ornament ornament;
  final double arrival;
  // 子页远景和顶景先落位，近景动作延续至入场结束。
  double get approach => 1 - _beat(arrival, .05, .64);
  double get enter => _beat(arrival, .14, .89);
  double get sway => math.sin(enter * math.pi * 2) * (1 - enter);
  final _HomeLayer? layer;
  const _Scenery(
    this.style,
    this.dark,
    this.scene, {
    this.bottomInset = 0,
    this.cover,
    this.ornament = Ornament.home,
    this.layer,
    this.arrival = 1,
  });

  bool get stars => style == BookTheme.orrery;
  Color get ink => style.ink(dark);
  Color get accent => style == BookTheme.petal ? rose : light;
  Color get light => Color(dark ? 0xffffd58c : 0xffc98939);
  Color get rose => Color(dark ? 0xffffabc5 : 0xffdc658a);

  @override
  bool shouldRepaint(_Scenery old) =>
      old.style != style ||
      old.dark != dark ||
      old.scene != scene ||
      old.layer != layer ||
      old.arrival != arrival ||
      old.ornament != ornament ||
      old.bottomInset != bottomInset ||
      old.cover != cover;

  @override
  void paint(Canvas canvas, Size size) {
    if (style == BookTheme.plain || size.isEmpty) return;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    switch (style) {
      case BookTheme.lantern:
        _LanternArt(this, canvas).trim(size);
      case BookTheme.seasons:
        _seasonArt(canvas, size);
      case BookTheme.folio:
        _Folio(this, canvas).paint(size);
      case BookTheme.tide:
        _tide(canvas, size);
      default:
        _paintScene(canvas, size);
    }
    canvas.restore();
  }

  void _paintScene(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    switch (scene) {
      case _Scene.caption:
        _caption(canvas, size);
      case _Scene.mark when ornament == Ornament.empty:
        _empty(canvas, size);
      case _Scene.mark:
      case _Scene.card:
      case _Scene.settings:
        _edge(canvas, size);
      case _Scene.navigation:
      case _Scene.tab:
        _navigation(canvas, size);
      case _Scene.page:
        if (_HomeBackdrop.scenes.contains(ornament)) {
          if (style == BookTheme.jade) {
            _Jade(this, canvas).paint(size);
          } else if (stars) {
            _Orrery(this, canvas).paint(size);
          } else {
            _Petal(this, canvas).paint(size);
          }
          break;
        }
        if (stars && ornament == Ornament.login) {
          _starGate(canvas, size);
        } else {
          _backdrop(canvas, size);
        }
      case _Scene.panel:
      case _Scene.sidebar:
        // 侧栏只点缀底角，避免与顶部的横幅和导航项重叠。
        final panel = scene == _Scene.panel;
        canvas.translate(0, h);
        final k = math.min(w / 210, h / 360).clamp(.4, 1.5);
        canvas.scale(k);
        if (style == BookTheme.jade) {
          final river = _Jade(this, canvas);
          if (panel) {
            final width = w / k;
            river._distance(width, width / 2, 0);
          }
          river.pine(const Offset(31, 0), .84, .48);
          river.ripples(const Offset(111, -9), 92, .38);
        } else if (stars) {
          if (panel) _sphere(canvas, const Offset(16, -6), 101, .22);
          _constellation(canvas, Offset(13, panel ? -90 : -58), panel ? .32 : .54);
          if (!panel) _moon(canvas, const Offset(132, -42), 12, .55);
        } else {
          canvas.scale(-1, 1);
          _Petal(this, canvas).jadeBranch(panel ? .38 : .68);
        }
      case _Scene.banner:
        if (ornament != Ornament.home) {
          _vignette(canvas, size);
          break;
        }
        final scale = math.min(w / 186, h / 120);
        canvas.translate(w, h);
        canvas.scale(scale);
        if (stars) {
          _glow(canvas, const Offset(-40, -40), 78, light.withValues(alpha: .21));
          _constellation(canvas, const Offset(-190, -7), .66);
          _sphere(canvas, const Offset(-39, -40), 36, .93);
          _moon(canvas, const Offset(-39, -40), 12, 1);
          _trail(canvas, const Offset(-68, -80), 38, .78);
        } else {
          canvas.translate(4, -9);
          canvas.scale(-.85, -.66);
          _Petal(this, canvas).peach(.94);
        }
      case _Scene.cover:
        final rect = cover!;
        canvas.translate(rect.bottomCenter.dx, rect.bottom);
        final half = rect.width / 2;
        if (stars) {
          canvas.translate(0, -13);
          canvas.rotate(-.055);
          for (final margin in [6.0, 14.0]) {
            canvas.drawOval(
              Rect.fromCenter(center: Offset.zero, width: rect.width + margin * 2, height: 22 + margin),
              _pen(ink, .36),
            );
          }
          _star(canvas, Offset(half + 8, 1), 5, light.withValues(alpha: .9));
          canvas.drawCircle(Offset(-half - 6, 0), 2.5, Paint()..color = ink.withValues(alpha: .55));
        } else {
          canvas.translate(half, 0);
          canvas.drawPath(
            Path()
              ..moveTo(-half, 4)
              ..quadraticBezierTo(12, 7, 8, -19)
              ..quadraticBezierTo(4, -29, 11, -45),
            _pen(ink, .52),
          );
          _flower(canvas, const Offset(7, -8), 7, .97);
          _flower(canvas, const Offset(10, -32), 4.5, .84);
          _flower(canvas, const Offset(-14, 4), 4, .85);
        }
      case _Scene.button:
        canvas.translate(w, h);
        canvas.scale(math.min(w / 116, h / 44));
        final contrast = dark ? const Color(0xff321443) : const Color(0xfffff0d4);
        if (stars) {
          canvas.rotate(-.32);
          for (final r in [24.0, 31.0]) {
            canvas.drawOval(Rect.fromCenter(center: const Offset(-15, 0), width: r * 2, height: r * .7), _pen(contrast, .42));
          }
          _star(canvas, const Offset(-16, -10), 5, contrast.withValues(alpha: .88));
        } else {
          canvas.drawPath(
            Path()
              ..moveTo(-36, 0)
              ..quadraticBezierTo(-7, -4, 0, -33),
            _pen(contrast, .64, 1.1),
          );
          _flower(canvas, const Offset(-9, -16), 6, .87);
          _flower(canvas, const Offset(-21, -6), 4.3, .82);
        }
    }
  }

  Paint _pen(Color color, double alpha, [double width = 1]) => Paint()
    ..color = color.withValues(alpha: alpha)
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round;

  void _glow(Canvas canvas, Offset point, double radius, Color color) {
    final rect = Rect.fromCircle(center: point, radius: radius);
    canvas.drawRect(rect, Paint()..shader = RadialGradient(colors: [color, color.withValues(alpha: 0)]).createShader(rect));
  }

  void _star(Canvas canvas, Offset p, double r, Color color) {
    final star = Path()..moveTo(p.dx, p.dy - r);
    for (final d in [Offset(r * .72, 0), Offset(0, r), Offset(-r * .72, 0), Offset(0, -r)]) {
      final end = p + d;
      star.quadraticBezierTo(p.dx, p.dy, end.dx, end.dy);
    }
    canvas.drawPath(star, Paint()..color = color);
  }

  void _moon(Canvas canvas, Offset p, double radius, double alpha) {
    _glow(canvas, p, radius * 2.1, light.withValues(alpha: .18 * alpha));
    final disk = Rect.fromCircle(center: p, radius: radius);
    final moon = Path.combine(
      PathOperation.difference,
      Path()..addOval(disk),
      Path()..addOval(disk.shift(Offset(radius * .44, -radius * .35))),
    );
    canvas.drawPath(moon, Paint()..color = light.withValues(alpha: alpha));
    _star(canvas, p + Offset(radius * .5, -radius * .27), radius * .39, ink.withValues(alpha: alpha));
  }

  void _trail(Canvas canvas, Offset p, double length, double alpha) {
    final end = p + Offset(length, -length * .49);
    canvas.drawLine(
      p,
      end,
      Paint()
        ..strokeWidth = 1.5
        ..shader = LinearGradient(
          colors: [
            light.withValues(alpha: alpha),
            light.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromPoints(p, end)),
    );
    _star(canvas, p, 5, light.withValues(alpha: alpha));
  }

  void _constellation(Canvas canvas, Offset origin, double alpha) {
    const points = [Offset(0, 4), Offset(34, -23), Offset(56, -18), Offset(87, -48), Offset(123, -29), Offset(143, -40)];
    final path = Path();
    final dot = Paint()..color = light.withValues(alpha: alpha);
    for (final (i, p) in points.indexed) {
      final q = origin + p;
      if (i == 0) {
        path.moveTo(q.dx, q.dy);
      } else {
        path.lineTo(q.dx, q.dy);
      }
      canvas.drawCircle(q, 1.65, dot);
      if (i.isOdd) _star(canvas, q, 6, dot.color);
    }
    canvas.drawPath(path, _pen(ink, alpha * .65, .85));
    for (var i = 0; i < 19; i++) {
      canvas.drawCircle(origin + Offset((i * 73 % 165).toDouble(), (i * 31 % 79) - 67.0), i % 4 == 0 ? 1.25 : .7, dot);
    }
  }

  void _sphere(Canvas canvas, Offset center, double radius, double alpha) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-.48);
    canvas.scale(radius / 60);
    final brass = _pen(light, alpha, 1.3);
    final violet = _pen(ink, alpha * .83, 1.1);
    canvas.drawCircle(Offset.zero, 60, brass);
    canvas.drawCircle(Offset.zero, 55, brass);
    canvas.drawCircle(Offset.zero, 46, violet);
    for (var i = 0; i < 60; i++) {
      final angle = i * math.pi / 30;
      canvas.drawLine(Offset.fromDirection(angle, i % 5 == 0 ? 51 : 56), Offset.fromDirection(angle, 60), brass);
    }
    canvas.drawLine(const Offset(0, -73), const Offset(0, 73), brass);
    canvas.drawOval(const Rect.fromLTWH(-25, -55, 50, 110), violet);
    canvas.drawOval(const Rect.fromLTWH(-76, -17, 152, 34), brass..strokeWidth = 2);
    canvas.drawOval(const Rect.fromLTWH(-76, -12, 152, 24), brass..strokeWidth = 1);
    for (final p in const [Offset(0, 71), Offset(0, -71), Offset(-58, -11), Offset(71, 7)]) {
      canvas.drawCircle(p, 3.8, Paint()..color = brass.color);
      _star(canvas, p, 9, brass.color);
    }
    canvas.restore();
  }

  void _flower(Canvas canvas, Offset p, double r, double alpha) {
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.scale(r / 10);
    canvas.rotate(p.dx);
    final petal = Path()
      ..cubicTo(-2, -1, -7, -9, -1.4, -10)
      ..lineTo(0, -8.6)
      ..lineTo(1.4, -10)
      ..cubicTo(7, -9, 2, -1, 0, 0);
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xfffff3e8), Color(0xfff5abb1), Color(0xffbd5369)],
      ).createShader(const Rect.fromLTWH(-4, -10, 8, 10))
      ..color = Colors.white.withValues(alpha: alpha);
    final border = _pen(rose, alpha * .8, .6);
    final pollen = Paint()..color = light.withValues(alpha: alpha);
    for (int i = 0; i < 5; i++) {
      canvas.rotate(2 * math.pi / 5);
      canvas.drawPath(petal, paint);
      canvas.drawPath(petal, border);
      canvas.drawLine(Offset.zero, const Offset(1, -4), border);
      canvas.drawCircle(const Offset(1, -4), .8, pollen);
    }
    canvas.drawCircle(Offset.zero, 1.8, pollen);
    canvas.restore();
  }

  void _butterfly(Canvas canvas, Offset center, double scale, double alpha) {
    final wing = Path()
      ..cubicTo(12, -18, 24, -19, 15, -4)
      ..quadraticBezierTo(14, 0, 7, 0)
      ..cubicTo(20, 7, 7, 18, 0, 1);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-.45);
    for (final side in [-1.0, 1.0]) {
      canvas.save();
      canvas.scale(side * scale, scale);
      canvas.drawPath(wing, Paint()..color = rose.withValues(alpha: alpha * .58));
      canvas.drawPath(wing, _pen(ink, alpha, 1.2));
      canvas.drawLine(Offset.zero, const Offset(13, -10), _pen(ink, alpha, .85));
      canvas.drawCircle(const Offset(12, -6), 1.6, Paint()..color = light.withValues(alpha: alpha));
      canvas.drawLine(Offset.zero, const Offset(4, -10), _pen(ink, alpha));
      canvas.restore();
    }
    canvas.restore();
  }
}

// 水面延伸到屏幕底边，让倒影从悬浮栏下方透出来。
void _waterLight(Canvas canvas, Rect lake, double x, Color color) {
  final glow = Rect.fromCenter(center: Offset(x, lake.center.dy), width: lake.width * .9, height: lake.height * 1.6);
  final shore = Path()
    ..moveTo(0, lake.top + lake.height * .40)
    ..quadraticBezierTo(lake.width * .32, lake.bottom, lake.width * .53, lake.top + lake.height * .75)
    ..quadraticBezierTo(lake.width * .85, lake.center.dy, lake.right, lake.top + lake.height * .72)
    ..lineTo(lake.right, lake.bottom)
    ..lineTo(0, lake.bottom);
  canvas.drawPath(shore, Paint()..color = color.withValues(alpha: .12));
  canvas.drawRect(
    lake,
    Paint()..shader = RadialGradient(colors: [color.withValues(alpha: .34), color.withValues(alpha: 0)]).createShader(glow),
  );
  final pen = Paint()..strokeCap = StrokeCap.round;
  for (int i = 0; i < 13; i++) {
    final p = Offset(x + math.sin(i * 2.4) * lake.width * .055, lake.top + lake.height * (i + .6) / 13);
    final dx = Offset(lake.width * (.018 + i % 4 * .018), 0);
    canvas.drawLine(
      p - dx,
      p + dx,
      pen
        ..strokeWidth = 1 + i % 3 * .6
        ..color = color.withValues(alpha: .52 - i * .025),
    );
  }
}
