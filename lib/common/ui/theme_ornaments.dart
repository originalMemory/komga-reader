part of 'landscape.dart';

/// 同一个用途在不同主题下有各自的图案。页面和控件只选择用途。
enum Ornament {
  home,
  library,
  groups,
  footprints,
  settings,
  login,
  search,
  detail,
  series,
  calendar,
  week,
  analysis,
  history,
  local,
  appearance,
  account,
  storage,
  backup,
  time,
  ranking,
  layout,
  turn,
  bookmark,
  success,
  warning,
  failure,
  info,
  loading,
  empty,
  menu,
  windowBar;

  bool get isDetail => this == detail || this == series;
  // 以内容标识固定图案，排序或翻页后不变。密集列表留出一部分无装饰项。
  static Ornament? forItem(String id) {
    const choices = [detail, calendar, local, account, turn, null];
    final hash = id.codeUnits.fold(0, (hash, unit) => (hash * 31 + unit) & 0x7fffffff);
    return choices[hash % choices.length];
  }
}

enum _EdgeVariant {
  glow(0),
  trail(1),
  layered(2),
  compact(3),
  standard(4);

  const _EdgeVariant(this.offset);
  final int offset;
}

extension _EdgeArt on _Scenery {
  // 窗口栏只传入可用宽度，图案两端都在按钮区之前收尾。
  void _caption(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final end = Offset(w - 6, h * .44);
    if (stars) {
      for (final dy in [0.0, 5.0]) {
        final arc = Path()
          ..moveTo(0, h + dy)
          ..cubicTo(w * .34, h * .83 + dy, w * .51, h * .04 + dy, end.dx, end.dy + dy);
        canvas.drawPath(arc, _pen(ink, .46, .9));
      }
      _moon(canvas, Offset(w * .56, h * .46), h * .30, .94);
      _star(canvas, Offset(w * .24, h * .52), 3.3, ink);
      _star(canvas, Offset(w * .82, h * .37), 4.5, light);
      canvas.drawCircle(Offset(w * .74, h * .69), 1.5, Paint()..color = ink);
    } else {
      final stem = Path()
        ..moveTo(2, h - 2)
        ..cubicTo(w * .40, h, w * .54, h * .15, end.dx, end.dy)
        ..moveTo(w * .49, h * .60)
        ..quadraticBezierTo(w * .57, h * .53, w * .65, h * .75);
      canvas.drawPath(stem, _pen(ink, .62, 1.25));
      _flower(canvas, Offset(w * .45, h * .64), h * .21, .93);
      _flower(canvas, Offset(w * .65, h * .75), h * .15, .87);
      _flower(canvas, Offset(w * .78, h * .39), h * .29, .95);
      _butterfly(canvas, Offset(w * .24, h * .36), .58, .84);
    }
  }

  void _empty(Canvas canvas, Size size) {
    final scale = math.min(size.width / 204, size.height / 100);
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale);
    _glow(canvas, Offset.zero, 50, accent.withValues(alpha: .16));
    if (stars) {
      final sky = _Orrery(this, canvas);
      sky.at(Offset.zero, () => sky._orbits(.48, 0, 0), scale: .69);
    } else if (style == BookTheme.petal) {
      final garden = _Petal(this, canvas);
      garden.at(const Offset(-8, 5), garden._letters, scale: .45, angle: -.12);
      garden.at(const Offset(20, -3), () => garden._marker(1, 0), scale: .68, angle: .25);
      garden.at(const Offset(83, -39), () => garden.sprigOfGold(.78), scale: .35);
    } else {
      canvas.drawCircle(const Offset(36, -19), 14, Paint()..color = Color(dark ? 0xffffdfa5 : 0xffffae72));
      canvas.drawPath(
        Path()
          ..moveTo(-101, 19)
          ..cubicTo(-65, 18, -63, -15, -34, -6)
          ..cubicTo(16, 16, 34, -29, 66, 1)
          ..quadraticBezierTo(80, 15, 101, 19)
          ..close(),
        Paint()..color = ink.withValues(alpha: .17),
      );
      canvas.drawPath(
        Path()
          ..moveTo(-82, 22)
          ..cubicTo(-39, 12, -40, 26, 9, 10)
          ..quadraticBezierTo(35, 0, 78, 21)
          ..quadraticBezierTo(0, 33, -82, 22),
        Paint()..color = ink.withValues(alpha: .23),
      );
      for (final (x, y, width) in const [(-58, 30, 45), (-23, 35, 61), (21, 29, 39)]) {
        canvas.drawOval(
          Rect.fromLTWH(x.toDouble(), y.toDouble(), width.toDouble(), 1.5),
          Paint()..color = ink.withValues(alpha: .35),
        );
      }
      canvas.translate(-27, -10);
      canvas.scale(.78);
      _crane(canvas, dark, _Crane.illustration);
    }
  }

  void _navigation(Canvas canvas, Size size) {
    final tab = scene == _Scene.tab;
    final w = size.width, h = size.height;
    if (tab) canvas.clipRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(h / 2)));
    canvas.translate(0, h);
    if (stars) {
      for (final dy in [0.0, 6.0]) {
        canvas.drawPath(
          Path()
            ..moveTo(-4, -5 + dy)
            ..cubicTo(w * .25, -h * .69 + dy, w * .64, 10 + dy, w + 4, -h * .61 + dy),
          _pen(ink, tab ? .51 : .23, 1.1),
        );
      }
      if (tab) {
        _moon(canvas, Offset(w - 15, -h * .52), 8.4, .96);
        _star(canvas, Offset(15, -h * .38), 4, light);
      } else {
        for (int i = 0; i < 11; i++) {
          _star(
            canvas,
            Offset(w * (i + .5) / 11, -8 - (i * 13 % 23).toDouble()),
            i % 3 == 0 ? 4 : 2,
            light.withValues(alpha: .68),
          );
        }
      }
    } else if (style == BookTheme.petal) {
      _Petal(this, canvas).navigation(w, h, tab);
    } else {
      final river = _Jade(this, canvas);
      if (tab) {
        river.accent(Offset(w - 10, -h * .42), .66);
      } else {
        river.reeds(const Offset(3, 4), .44);
        river.ripples(Offset(w * .78, -8), w * .2, .36);
      }
      canvas.scale(w / 100, h / 54);
      final far = Path()
        ..moveTo(0, -16)
        ..cubicTo(14, -31, 24, -10, 39, -12)
        ..cubicTo(65, -14, 61, -1, 78, -11)
        ..quadraticBezierTo(92, -22, 100, -19)
        ..lineTo(100, 0)
        ..lineTo(0, 0)
        ..close();
      final near = Path()
        ..moveTo(0, -14)
        ..cubicTo(30, -3, 44, -12, 59, -6)
        ..quadraticBezierTo(87, -2, 100, -25)
        ..lineTo(100, 0)
        ..lineTo(0, 0)
        ..close();
      canvas.drawPath(far, Paint()..color = ink.withValues(alpha: tab ? .25 : .11));
      canvas.drawPath(near, Paint()..color = ink.withValues(alpha: tab ? .37 : .14));
    }
  }

  // 局部景色从右下角向内生长，边界交给卡片自身的圆角裁切。
  void _edge(Canvas canvas, Size size) {
    final settings = scene == _Scene.settings, mark = scene == _Scene.mark;
    final large = ornament == Ornament.week || ornament == Ornament.analysis;
    final (scale, alpha) = switch (scene) {
      _Scene.mark => (math.min(size.width / 100, size.height / 27), .94),
      _Scene.settings => (math.min(size.width / 212, math.min(size.height / 44, 2.8)), .33),
      _ when large => (math.min(size.width / 285, 1.48), .62),
      _ => (math.min(.90, math.min(size.width / 300, size.height / 93)), .49),
    };
    canvas.translate(size.width, size.height);
    canvas.scale(scale);
    if (style == BookTheme.petal) {
      if (mark) canvas.scale(.74);
      _Petal(this, canvas).sprig(ornament, alpha);
      return;
    }
    if (style == BookTheme.jade) {
      final river = _Jade(this, canvas);
      switch (ornament) {
        case Ornament.footprints || Ornament.history || Ornament.calendar || Ornament.time:
          river.ripples(const Offset(-40, -6), 39, alpha);
          river.accent(const Offset(-19, -14), .86);
          return;
        case Ornament.settings || Ornament.account || Ornament.appearance || Ornament.storage:
          river.spray(const Offset(-2, -26), .54, alpha);
          return;
        case Ornament.library || Ornament.groups || Ornament.local:
          river.pine(const Offset(-15, 3), .34, alpha);
          return;
        default:
          break;
      }
    }
    if (settings) {
      if (stars && ornament == Ornament.local) {
        canvas.scale(.56);
        _constellation(canvas, const Offset(-156, -1), .32);
        return;
      }
      if (style == BookTheme.jade && ornament == Ornament.backup) {
        for (final (x, y, r) in const [(-19, -16, 25), (-53, -8, 27), (-33, -11, 13)]) {
          canvas.drawOval(
            Rect.fromCenter(center: Offset(x.toDouble(), y.toDouble()), width: r * 2.0, height: 1.7),
            Paint()..color = ink.withValues(alpha: .19),
          );
        }
      }
    }
    final variant = switch (ornament) {
      Ornament.backup when settings && style == BookTheme.jade => _EdgeVariant.layered,
      Ornament.account when settings => _EdgeVariant.trail,
      Ornament.calendar || Ornament.time || Ornament.appearance || Ornament.home || Ornament.success => _EdgeVariant.glow,
      Ornament.history || Ornament.turn || Ornament.footprints || Ornament.backup || Ornament.info => _EdgeVariant.trail,
      Ornament.local || Ornament.library || Ornament.storage || Ornament.layout || Ornament.empty => _EdgeVariant.layered,
      Ornament.settings || Ornament.bookmark || Ornament.menu || Ornament.account || Ornament.failure => _EdgeVariant.compact,
      _ => _EdgeVariant.standard,
    };
    if (variant == _EdgeVariant.trail) {
      if (stars) {
        canvas.translate(-2, -2);
        canvas.scale(.51);
        _constellation(canvas, const Offset(-151, -1), alpha);
        if (!mark) _trail(canvas, const Offset(-84, -29), 31, alpha);
      } else {
        for (final (x, y, w) in const [(-95, -3, 24), (-58, -4, 38), (-67, -8, 17), (-39, -11, 31), (-16, -17, 19)]) {
          canvas.drawLine(
            Offset(x.toDouble(), y.toDouble()),
            Offset((x + w).toDouble(), y.toDouble()),
            _pen(ink, alpha * .62, 1.3),
          );
        }
        canvas.drawPath(
          Path()
            ..moveTo(-48, -1)
            ..quadraticBezierTo(-19, -5, 2, -18)
            ..lineTo(2, 2)
            ..lineTo(-48, 2),
          Paint()..color = ink.withValues(alpha: alpha * .35),
        );
        canvas.scale(.73);
        for (final p in const [Offset(-103, -19), Offset(-86, -27), Offset(-71, -22)]) {
          canvas.drawPath(_gull.shift(p), _pen(ink, alpha, 1.55));
        }
      }
      return;
    }
    if (stars) {
      final x = -14.0 - variant.offset * 6;
      if (!mark) _glow(canvas, Offset(x, 1), 34, ink.withValues(alpha: alpha * .24));
      for (final dy in [0.0, 6.0]) {
        canvas.drawPath(
          Path()
            ..moveTo(-100, 2 + dy)
            ..cubicTo(-64, 1 + dy, -39, -31 + dy, 8, -13 + dy),
          _pen(ink, alpha * .57, 1.05),
        );
      }
      if (variant == _EdgeVariant.glow || large) {
        _moon(canvas, const Offset(-31, -16), 8, alpha);
      } else {
        _star(canvas, Offset(x, -16), variant == _EdgeVariant.compact ? 4 : 6, light.withValues(alpha: alpha));
      }
      for (final (i, p) in const [
        Offset(-72, -5),
        Offset(-58, -16),
        Offset(-45, -5),
        Offset(-13, -10),
        Offset(-7, -23),
      ].indexed) {
        if (i == 0 || i == 3) {
          _star(canvas, p, 3.3, ink.withValues(alpha: alpha * .85));
        } else {
          canvas.drawCircle(p, 1.2, Paint()..color = light.withValues(alpha: alpha));
        }
      }
    } else {
      final sun = Color(dark ? 0xffffdfa5 : 0xfff49d61);
      if (variant == _EdgeVariant.glow || large || variant == _EdgeVariant.standard) {
        canvas.drawCircle(Offset(large ? -39 : -31, -16), 6, Paint()..color = sun.withValues(alpha: alpha));
      }
      if (variant == _EdgeVariant.compact) canvas.scale(.78, .92);
      final far = Path()
        ..moveTo(-100, 1)
        ..cubicTo(-74, -1, -69, variant == _EdgeVariant.layered ? -24 : -17, -49, variant == _EdgeVariant.layered ? -16 : -11)
        ..cubicTo(-32, -6, -17, -26, 1, -20)
        ..lineTo(1, 2)
        ..close();
      final near = Path()
        ..moveTo(-76, 1)
        ..cubicTo(-56, -12, -39, 0, -23, -9)
        ..quadraticBezierTo(-11, -16, 2, -12)
        ..lineTo(2, 2)
        ..close();
      canvas.drawPath(far, Paint()..color = ink.withValues(alpha: alpha * .21));
      canvas.drawPath(near, Paint()..color = ink.withValues(alpha: alpha * .36));
      if (variant == _EdgeVariant.layered || variant == _EdgeVariant.compact) {
        for (final (x, h) in const [(-28, 10), (-18, 17), (-10, 13)]) {
          _fir(canvas, x.toDouble(), -3, h.toDouble(), ink.withValues(alpha: .65 * alpha));
        }
      }
      canvas.drawPath(
        Path()
          ..moveTo(-56, 1)
          ..cubicTo(-28, -4, -23, 0, 2, -9)
          ..lineTo(2, 2)
          ..close(),
        Paint()..color = ink.withValues(alpha: alpha * .48),
      );
      if (large || mark && variant != _EdgeVariant.compact) {
        canvas.scale(.63);
        for (final p in const [Offset(-108, -26), Offset(-94, -34), Offset(-82, -30)]) {
          canvas.drawPath(_gull.shift(p), _pen(ink, alpha, 1.45));
        }
      }
    }
  }
}

void _fir(Canvas canvas, double x, double y, double height, Color color) {
  final pine = Path()..addRect(Rect.fromLTWH(x - height * .014, y - height * .19, height * .028, height * .19));
  for (var i = 0; i < 5; i++) {
    final top = y - height + height * .14 * i;
    final r = height * (.063 + .019 * i);
    final base = top + height * .31;
    pine
      ..moveTo(x, top)
      ..quadraticBezierTo(x + r * .42, base - r * .25, x + r, base)
      ..quadraticBezierTo(x, base + r * .45, x - r, base)
      ..quadraticBezierTo(x - r * .45, base - r * .25, x, top)
      ..close();
  }
  canvas.drawPath(pine, Paint()..color = color);
}
