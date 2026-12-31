part of 'landscape.dart';

// 图集按半尺寸导出。标题和空状态的草木共用这张透明图。
const _twigLamp = Rect.fromLTRB(31, 30, 355, 165);
const _brushScroll = Rect.fromLTRB(455, 31, 679, 155);
const _foldingFan = Rect.fromLTRB(88, 193, 300, 324);
const _bindings = Rect.fromLTRB(420, 209, 728, 315);
const _mapleBank = Rect.fromLTRB(21, 386, 362, 466);
const _bambooBank = Rect.fromLTRB(417, 346, 692, 489);

void _spot(Canvas c, ui.Image image, Rect src, Rect box, [Alignment alignment = Alignment.centerRight]) {
  final fit = applyBoxFit(BoxFit.contain, src.size, box.size);
  c.drawImageRect(image, src, alignment.inscribe(fit.destination, box), Paint()..filterQuality = FilterQuality.medium);
}

class LanternTrim extends StatelessWidget {
  final Ornament ornament;
  final bool footer;
  const LanternTrim(this.ornament, {super.key, this.footer = false});

  @override
  Widget build(BuildContext context) {
    final art = _Scenery(BookTheme.lantern, Theme.brightnessOf(context) == Brightness.dark, _Scene.mark, ornament: ornament);
    return SizedBox(
      width: footer ? double.infinity : 112,
      height: footer ? 26 : 28,
      child: _LanternSprites(const ['trim'], (images) => _TrimArt(art, images['trim']!.image, footer)),
    );
  }
}

class _TrimArt extends CustomPainter {
  final _Scenery art;
  final ui.Image image;
  final bool footer;
  const _TrimArt(this.art, this.image, this.footer);

  @override
  void paint(Canvas c, Size size) {
    final w = size.width, h = size.height;
    if (footer) {
      final bank = art.ornament == Ornament.backup || art.ornament == Ornament.account;
      _spot(c, image, bank ? _bambooBank : _mapleBank, Rect.fromLTWH(-4, 0, w * .54, h + 3), Alignment.bottomLeft);
      _spot(c, image, bank ? _mapleBank : _bindings, Rect.fromLTWH(w * .54, -1, w * .46 + 3, h + 4));
      return;
    }
    final ink = _LanternArt(art, c);
    switch (art.ornament) {
      case Ornament.library || Ornament.history || Ornament.backup || Ornament.bookmark:
        _spot(c, image, _brushScroll, Rect.fromLTWH(0, 0, w * .49, h));
        for (int i = 0; i < 3; i++) {
          ink.paw(Offset(63 + 11.0 * i, i == 1 ? 10 : 18), .57, i.isEven ? -.32 : .18);
        }
        c.drawRRect(RRect.fromLTRBR(98, 8, 108, 22, const Radius.circular(1.5)), ink.fill(const Color(0xffac3625)));
        c.drawRect(const Rect.fromLTWH(99.6, 9.6, 6.8, 10.8), ink.line(const Color(0xffffe5a8), 1, .65));
        ink.paw(const Offset(103, 16), .32, -.18);
      case Ornament.appearance || Ornament.settings:
        _spot(c, image, _foldingFan, Offset.zero & size);
      case Ornament.local || Ornament.storage:
        _spot(c, image, _bindings, Offset.zero & size);
      case Ornament.calendar || Ornament.time:
        _spot(c, image, _mapleBank, Offset.zero & size);
      default:
        _spot(c, image, _twigLamp, Offset.zero & size);
    }
  }

  @override
  bool shouldRepaint(_TrimArt old) => old.image != image || old.footer != footer || art.shouldRepaint(old.art);
}

class _EmptyFox extends StatelessWidget {
  final _Scenery art;
  final bool search;
  const _EmptyFox(this.art, this.search);

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return RepeatingAnimationBuilder<double>(
      duration: const Duration(seconds: 10),
      animatable: Tween(begin: 0, end: 1),
      paused: still,
      builder: (_, phase, _) => _LanternSprites(const [
        'empty',
        'trim',
      ], (images) => _EmptyFoxArt(art, images['empty']!.image, images['trim']!.image, search, still ? 0 : phase)),
    );
  }
}

class _EmptyFoxArt extends CustomPainter {
  final _Scenery art;
  final ui.Image fox, trim;
  final bool search;
  final double t;
  const _EmptyFoxArt(this.art, this.fox, this.trim, this.search, this.t);

  @override
  bool shouldRepaint(_EmptyFoxArt old) =>
      old.fox != fox || old.trim != trim || old.search != search || old.t != t || art.shouldRepaint(old.art);

  @override
  void paint(Canvas c, Size size) {
    final k = math.min(size.width / 256, size.height / 100);
    if (k <= 0) return;
    c.save();
    c.translate((size.width - 256 * k) / 2, (size.height - 100 * k) / 2);
    c.scale(k);
    final ink = _LanternArt(art, c);
    final wave = 2 * math.pi * t;
    final breath = math.sin(2 * wave + .18 * math.sin(wave));
    c.save();
    c.translate(128, 89);
    c.scale(1, .075);
    art._glow(c, Offset.zero, 127, ink.green.withAlpha(64));
    c.restore();
    _spot(c, trim, _bambooBank, Rect.fromLTWH(search ? 22 : 0, 34, 108, 58), Alignment.bottomLeft);
    c.save();
    c.translate(256, 0);
    c.scale(-1, 1);
    _spot(c, trim, search ? _bambooBank : _mapleBank, Rect.fromLTWH(0, 48, 83, 44), Alignment.bottomLeft);
    c.restore();
    // 两格原画均为 1254 × 627。按原画坐标定位关节，书封和支撑爪不随胸腔移动。
    final src = Rect.fromLTWH(0, search ? 418 : 0, 836, 418);
    final twitch = _weight(.54, .558, t) * (1 - _weight(.558, .603, t));
    final reach = _weight(.21, .34, t) * (1 - _weight(.45, .61, t));
    final press = _weight(.31, .38, t) * (1 - _weight(.42, .54, t));
    final look = _weight(.09, .33, t) * (1 - _weight(.45, .72, t));
    _lanternMesh(c, fox, src, 48, 30, (u, v) {
      final x = u * 1254, y = v * 627;
      var p = Offset(x, y);
      if (!search) {
        final shoulder = _weight(180, 430, x) * (1 - _weight(620, 810, x)) * (1 - _weight(145, 326, y));
        final ear = _weight(680, 745, x) * (1 - _weight(797, 875, x)) * (1 - _weight(84, 173, y));
        final tail = _weight(390, 665, x) * (1 - _weight(730, 821, x)) * _weight(364, 524, y);
        p = _pivot(p, const Offset(753, 146), -.15 * ear * twitch);
        p = _pivot(p, const Offset(486, 415), -.058 * tail * math.sin(wave));
        p -= Offset(0, 13 * breath * shoulder);
      } else {
        final head = _weight(644, 785, x) * (1 - _weight(294, 363, y));
        final elbow = _weight(682, 767, x) * (1 - _weight(850, 904, x)) * _weight(280, 331, y) * (1 - _weight(331, 371, y));
        // 沿木轴方向投影，让两端同步滚动，支撑爪留在地上。
        final axis = x + .53 * (y - 365);
        final roller = _weight(742, 785, axis) * _weight(331, 373, y);
        final tail = (1 - _weight(110, 460, x)) * _weight(222, 396, y);
        p = _pivot(p, const Offset(736, 204), head * (.095 * look + .015 * breath));
        p = _pivot(p, const Offset(366, 393), tail * .066 * math.sin(wave * 2));
        p -= Offset(0, 8 * breath * _weight(332, 485, x) * (1 - _weight(90, 365, y)));
        final paper = _weight(860, 1170, axis);
        final ripple = roller * math.sin(math.pi * paper);
        p += Offset(
          14 * elbow * reach + 29 * math.max(elbow, roller) * press * (1 - paper),
          elbow * (5 * press - 14 * math.sin(math.pi * reach)) - 12 * ripple * press,
        );
      }
      return p * .157 + Offset(26, search ? 2 : 0);
    });
    if (search) {
      ink.firefly(Offset(205 + 9 * math.cos(wave) - 6 * look, 32 + 5 * math.sin(2 * wave) + 15 * look), 1);
    } else {
      c.save();
      c.translate(222 + 9 * math.sin(2 * wave), 13 + 61 * t);
      c.rotate(.32 + .68 * math.sin(2 * wave));
      final a = _weight(0, .09, t) * (1 - _weight(.84, 1, t));
      c.drawImageRect(
        trim,
        const Rect.fromLTRB(220, 420, 264, 449),
        const Rect.fromLTWH(-9, -4, 19, 12.5),
        Paint()
          ..filterQuality = FilterQuality.medium
          ..color = Colors.white.withValues(alpha: a),
      );
      c.restore();
    }
    c.restore();
  }
}

const _bronzeBells = Rect.fromLTRB(14, 43, 368, 196);
const _bambooSlips = Rect.fromLTRB(428, 23, 746, 220);
const _ribbonBooks = Rect.fromLTRB(10, 253, 369, 490);
const _lattice = Rect.fromLTRB(417, 244, 724, 483);

class _LanternPanelCorner extends StatelessWidget {
  final Alignment? side;
  const _LanternPanelCorner(this.side);

  @override
  Widget build(BuildContext context) {
    return _LanternSprites(const ['panel'], (images) => _CornerArt(images['panel']!.image, side));
  }
}

class _CornerArt extends CustomPainter {
  final ui.Image image;
  final Alignment? side;
  const _CornerArt(this.image, this.side);

  @override
  void paint(Canvas c, Size size) {
    // 目录和设置贴各自的屏幕外缘，居中弹窗避开右下操作按钮。
    final h = math.min(size.height * .28, size.width * (side == null ? .15 : .27));
    if (side != Alignment.centerRight) {
      c.translate(size.width, 0);
      c.scale(-1, 1);
    }
    final w = h * _lattice.size.aspectRatio;
    c.drawImageRect(
      image,
      _lattice,
      Rect.fromLTWH(size.width - w, size.height - h, w, h),
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Colors.white.withAlpha(side == null ? 24 : 36),
    );
  }

  @override
  bool shouldRepaint(_CornerArt old) => old.image != image || old.side != side;
}

class _LanternSeal extends StatelessWidget {
  final Ornament ornament;
  final Size size;
  const _LanternSeal(this.ornament, this.size);

  @override
  Widget build(BuildContext context) {
    final src = switch (ornament) {
      Ornament.appearance => _foldingFan,
      Ornament.warning => _mapleBank,
      Ornament.detail || Ornament.bookmark => _ribbonBooks,
      Ornament.layout => _lattice,
      Ornament.menu || Ornament.turn => _bambooSlips,
      _ => _bronzeBells,
    };
    final sheet = src == _foldingFan || src == _mapleBank ? 'trim' : 'panel';
    final swing = ornament == Ornament.windowBar && size.height > 28 && !MediaQuery.disableAnimationsOf(context);
    return SizedBox.fromSize(
      size: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: swing ? 0 : 1, end: 1),
        duration: const Duration(milliseconds: 1200),
        builder: (_, t, _) => _LanternSprites([sheet], (images) => _SealArt(images[sheet]!.image, src, t)),
      ),
    );
  }
}

class _SealArt extends CustomPainter {
  final ui.Image image;
  final Rect src;
  final double t;
  const _SealArt(this.image, this.src, this.t);

  @override
  void paint(Canvas c, Size size) {
    if (size.isEmpty) return;
    if (src != _bronzeBells || t == 1) {
      _spot(c, image, src, Offset.zero & size);
      return;
    }
    final k = math.min(size.width / src.width, size.height / src.height);
    c.translate(size.width - src.width * k, (size.height - src.height * k) / 2);
    c.scale(k);
    // 枝条不动，铜铃和红穗从挂点摆动一次后停稳。
    _lanternMesh(c, image, src, 32, 12, (u, v) {
      final p = Offset(u * src.width, v * src.height);
      final weight = _weight(.70, .77, u) * _weight(.09, .34, v);
      final wave = math.sin(4 * math.pi * t - (u - .78) * 5);
      return _pivot(p, Offset(p.dx, 22), weight * wave * .15 * (1 - t) * (1 - t));
    });
  }

  @override
  bool shouldRepaint(_SealArt old) => image != old.image || src != old.src || t != old.t;
}
