part of 'landscape.dart';

/// 萤火先行，金边随选中项移动。再次点击时从正在显示的位置出发。
class LanternTrack extends ImplicitlyAnimatedWidget {
  final int index;
  final Ornament tab;
  const LanternTrack({super.key, required this.index, required this.tab, required super.duration})
    : super(curve: Curves.easeInOutCubic);

  @override
  AnimatedWidgetBaseState<LanternTrack> createState() => _LanternTrackState();
}

class _LanternTrackState extends AnimatedWidgetBaseState<LanternTrack> {
  Tween<double>? _slot;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _slot = visitor(_slot, widget.index.toDouble(), (v) => Tween<double>(begin: v)) as Tween<double>;
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.brightnessOf(context) == Brightness.dark;
    return CustomPaint(
      painter: _FlightTrack(
        _Scenery(BookTheme.lantern, dark, _Scene.tab, ornament: widget.tab),
        _slot!.evaluate(animation),
        widget.index,
        animation.value,
      ),
    );
  }
}

class _FlightTrack extends CustomPainter {
  final _Scenery art;
  final double position, t;
  final int index;
  const _FlightTrack(this.art, this.position, this.index, this.t);

  @override
  void paint(Canvas c, Size size) {
    final w = size.width / 4;
    final delta = index - position;
    final lift = math.sin(t * math.pi);
    final extra = math.min(w * .36 * lift, delta.abs() * w);
    final x = position * w;
    final ink = _LanternArt(art, c);
    c.save();
    c.translate(x + (delta < 0 ? -extra : 0), 0);
    ink.tab(Size(w + extra, size.height), settled: _weight(.73, .98, 1 - delta.abs()));
    c.restore();
    if (lift < .001) return;
    final light = Offset(x + w * .5 + delta.sign * (w * .3 * lift + extra), size.height * .5 - 20 * lift);
    for (int i = 1; i <= 4; i++) {
      ink.spark(light + Offset(-delta.sign * i * 6, i * i * .62), lift * (1 - i * .18));
    }
    ink.firefly(light, lift);
  }

  @override
  bool shouldRepaint(_FlightTrack old) =>
      position != old.position || t != old.t || index != old.index || art.shouldRepaint(old.art);
}

extension _NavigationInk on _LanternArt {
  void firefly(Offset p, double a) {
    c.save();
    c.translate(p.dx, p.dy);
    art._glow(c, Offset.zero, 14, const Color(0xffffae2a).withValues(alpha: .72 * a));
    c.rotate(.53);
    for (final angle in [-.72, .72]) {
      c.save();
      c.rotate(angle);
      c.drawOval(const Rect.fromLTWH(-1.36, -8, 2.72, 6.6), fill(const Color(0xffffedc2), .92 * a));
      c.restore();
    }
    c.drawCircle(const Offset(0, -2.7), 1.3, fill(const Color(0xff905121), a));
    c.drawCircle(Offset.zero, 2.1, fill(const Color(0xffffbd45), a));
    c.drawCircle(Offset.zero, 1.25, fill(Colors.white, a));
    c.restore();
  }

  void tab(Size size, {bool wide = false, double settled = 1}) {
    final w = size.width, h = size.height;
    final dark = art.dark;
    final bounds = (Offset.zero & size).deflate(1);
    final rim = RRect.fromRectAndRadius(bounds, Radius.circular(wide ? 15 : h / 2));
    final colors = dark
        ? const [Color(0xff475944), Color(0xff594832), Color(0xff424d38)]
        : const [Color(0xfffff6d9), Color(0xfff7dfae), Color(0xfffff8df)];
    c.drawRRect(rim, Paint()..shader = ui.Gradient.linear(bounds.topLeft, bounds.bottomRight, colors, const [0, .55, 1]));
    c.drawRRect(rim, line(gold, .98, 1.2));
    c.drawRRect(rim.deflate(2), line(const Color(0xffffe0a3), dark ? .32 : .8, .7));
    if (w < 62 || settled == 0) return;
    c.save();
    c.clipRRect(rim);
    c.translate(0, (1 - settled) * h / 2);
    c.scale(1, settled);
    final k = math.min(1.0, w / 88);
    switch (art.ornament) {
      case Ornament.home:
        if (!wide) branch(Offset(1, h * .62), .18 * k, -.86, alpha: .85);
        branch(Offset(w + 1, h * .47), wide ? -.3 : -.16 * k, -.84, alpha: .85);
      case Ornament.library:
        c.translate(w - 1, h - (wide ? 5 : 12));
        c.scale(wide ? math.min(1.32, w / 158) : k * .68);
        for (int i = 0; i < 3; i++) {
          final r = Rect.fromLTWH(-30 + i * 3, -7.5 * (i + 1), 36, 7);
          c.drawRect(r, fill(i == 1 ? const Color(0xff724131) : const Color(0xff243e45)));
          c.drawRect(r.deflate(.4), line(gold, .9, .8));
          c.drawRect(Rect.fromLTWH(r.left + 3, r.top + 1.5, 11, 4), fill(const Color(0xfff5d9a5)));
        }
      case Ornament.footprints:
        if (!wide) {
          branch(Offset(0, h * .55), .15 * k, -.74, alpha: .76);
          for (final x in [12.0, w - 12]) {
            final path = Path()
              ..moveTo(x, 5)
              ..quadraticBezierTo(x < w / 2 ? -4 : w + 4, h / 2, x, h - 5);
            c.drawPath(path, line(const Color(0xff66422b), .9, 3.4));
            c.drawPath(path, line(gold, 1, 1.45));
          }
        }
        c.translate(w - (wide ? 21 : 17 * k), h * .63);
        c.scale(k);
        c.drawRRect(RRect.fromLTRBR(-4, -6, 4, 6, const Radius.circular(1)), fill(const Color(0xffaa3725)));
        paw(Offset.zero, .4, -.28);
      case Ornament.settings:
        light(Offset(w - (wide ? 23 : 13 * k), h * .43), wide ? .42 : .29 * k, -.09, alpha: .94);
      default:
        break;
    }
    c.restore();
  }
}

class LanternSidebar extends CustomPainter {
  final bool dark;
  const LanternSidebar(this.dark);

  @override
  void paint(Canvas c, Size size) {
    final ink = _LanternArt(_Scenery(BookTheme.lantern, dark, _Scene.sidebar), c);
    final rect = Offset.zero & size;
    final rim = RRect.fromRectAndRadius(rect.deflate(1), const Radius.circular(19));
    final colors = dark ? const [Color(0xff173c30), Color(0xff0d2b26)] : const [Color(0xfffaf5e5), Color(0xffdce8da)];
    c.drawRRect(rim, Paint()..shader = ui.Gradient.linear(rect.topLeft, rect.bottomRight, colors));
    c.drawRRect(rim, ink.line(ink.gold, .86, 1.4));
    c.drawRRect(rim.deflate(3), ink.line(ink.gold, .32, .65));
    ink.branch(Offset(size.width, 9), -.49, -.58, alpha: .67);
  }

  @override
  bool shouldRepaint(LanternSidebar old) => old.dark != dark;
}

class LanternPerch extends StatelessWidget {
  final int selected;
  const LanternPerch({super.key, required this.selected});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.brightnessOf(context) == Brightness.dark;
    final reduced = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      key: ValueKey((selected, reduced)),
      tween: Tween(begin: reduced ? 1 : 0, end: 1),
      duration: const Duration(milliseconds: 1500),
      builder: (_, t, _) => _LanternSprites(const [
        'grove',
        'chase',
      ], (images) => _PerchArt(images['grove']!.image, images['chase']!.image, dark, t)),
    );
  }
}

class _PerchArt extends CustomPainter {
  final ui.Image grove, fox;
  final bool dark;
  final double t;
  const _PerchArt(this.grove, this.fox, this.dark, this.t);

  @override
  void paint(Canvas c, Size size) {
    if (size.isEmpty) return;
    c.save();
    c.clipRect(Offset.zero & size);
    final k = math.min(size.width / 212, size.height / 222);
    if (k < .45) {
      c.restore();
      return;
    }
    c.translate((size.width - 212 * k) / 2, size.height - 250 * k);
    c.scale(k);
    final ink = _LanternArt(_Scenery(BookTheme.lantern, dark, _Scene.sidebar), c);
    ink.branch(const Offset(-4, 184), 1.03, -1.25, alpha: .77);
    ink.branch(const Offset(224, 215), -.61, 1.16, alpha: .8);
    final rock = Rect.fromLTWH(0, 0, grove.width * .42, grove.height.toDouble());
    _lanternMesh(
      c,
      grove,
      rock,
      1,
      16,
      (u, v) => Offset(212 * u, 336 * v - 60),
      color: (_, v) => Colors.white.withValues(alpha: _weight(.22, .56, v)),
    );
    final rise = math.sin(t * math.pi);
    ink.firefly(Offset(170 - 12 * rise, 59 - 23 * rise), 1);
    _lanternMesh(c, fox, _chaseFrames.first, 24, 24, (u, v) {
      final p = Offset(30 + 134 * u, 63 + 125 * v);
      final head = _weight(.4, .75, u) * (1 - _weight(.25, .58, v));
      return _pivot(p, const Offset(135, 122), -.085 * rise * head) +
          Offset(0, -2 * rise * (1 - v) - 5 * (1 - _weight(.07, .42, u)) * math.sin(t * math.pi * 2));
    });
    c.restore();
  }

  @override
  bool shouldRepaint(_PerchArt old) => old.t != t || old.dark != dark || old.grove != grove || old.fox != fox;
}
