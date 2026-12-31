part of 'landscape.dart';

/// 铅印以窗边书桌和拱窗藏书室为主景。小空间只取书脊、笔尖或火漆。
class _Folio {
  final _Scenery art;
  final Canvas canvas;
  _Folio(this.art, this.canvas);

  bool get dark => art.dark;
  Color get ink => art.ink;
  Color get brass => dark ? const Color(0xffdba969) : const Color(0xff945b29);
  Color get wood => dark ? const Color(0xff573629) : const Color(0xff99633d);
  Color get shadow => dark ? const Color(0xff211618) : const Color(0xff542e21);
  static const cream = Color(0xffffe4ac), gold = Color(0xffebba75), green = Color(0xff275048), wax = Color(0xff9d3928);
  final _brush = Paint();

  void _box(double x, double y, double w, double h, Color c, [double radius = 0]) {
    final rect = Rect.fromLTWH(x, y, w, h);
    _brush.color = c;
    if (radius == 0) {
      canvas.drawRect(rect, _brush);
    } else {
      canvas.drawRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)), _brush);
    }
  }

  void _oval(double x, double y, double rx, double ry, Color c) =>
      canvas.drawOval(Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2), _brush..color = c);
  void _fill(Path path, Color c) => canvas.drawPath(path, _brush..color = c);
  void _stroke(Path path, Color c, [double width = 1]) => canvas.drawPath(path, art._pen(c, c.a, width));
  void _at(double x, double y, double scale, void Function() draw, {double angle = 0}) {
    if (scale == 0) return;
    canvas.save();
    canvas.translate(x, y);
    canvas.scale(scale);
    if (angle != 0) canvas.rotate(angle);
    draw();
    canvas.restore();
  }

  static double scale(Size size, double inset) => math.min(1.55, math.min(size.width / 390, (size.height - inset) / 490));

  static double center(double w) => w * (w > 600 ? .57 : .50);

  void paint(Size size) {
    final w = size.width, h = size.height;
    switch (art.scene) {
      case _Scene.page:
        final k = scale(size, art.bottomInset);
        if (k <= 0) return;
        canvas.translate(0, h - art.bottomInset);
        canvas.scale(k);
        _page(w / k, art.bottomInset / k);
      case _Scene.banner:
        if (art.ornament == Ornament.home) {
          final p = Offset(w - 37, h - 36);
          art._glow(canvas, p, h * .5, gold.withValues(alpha: .42));
          _at(p.dx, p.dy, 1.28, () => _seal(1));
        } else if (art.ornament == Ornament.login) {
          _at(w - 55, h * .87, math.min(w / 425, h / 219), _lamp);
        } else {
          _at(w - 80, h * .56, math.min(w / 350, h / 139), _ticket, angle: -.22);
        }
      case _Scene.cover:
        final r = art.cover!;
        _at(r.right - 3, r.bottom - 5, .74, () => _seal(.93), angle: .28);
        _at(r.left + 1, r.bottom + 2, .56, () => _quill(.77), angle: -.84);
      case _Scene.panel:
      case _Scene.sidebar:
        _at(36, h - 23, math.min(w / 220, 1.45), () => _letter(.33), angle: -.21);
        _at(w - 60, h - 10, .91, () => _quill(.47));
      case _Scene.navigation:
      case _Scene.tab:
      case _Scene.button:
        final color = art.scene == _Scene.button ? (dark ? shadow : cream) : ink;
        _rules(w, h, color);
        if (art.scene == _Scene.tab) {
          _fill(
            Path()
              ..moveTo(w - 22, 0)
              ..relativeLineTo(0, 16)
              ..relativeLineTo(5, -5)
              ..relativeLineTo(5, 5)
              ..relativeLineTo(0, -16),
            dark ? gold : wax,
          );
        }
      case _Scene.caption:
        _at(w - 40, h / 2, .72, () => _nib(.81));
        _stroke(
          Path()
            ..moveTo(8, h * .63)
            ..lineTo(w - 59, h * .63)
            ..moveTo(26, h * .63 + 3)
            ..lineTo(w - 67, h * .63 + 3),
          brass.withValues(alpha: .56),
        );
      case _Scene.mark when art.ornament == Ornament.empty:
        _at(w / 2, h * .56, math.min(w / 156, h / 91), () {
          _book(-58, 17, 110, 14, green, .78);
          _book(-47, 2, 98, 15, wax, .79);
          _at(-10, 0, .79, _cat);
          _inkwell(46, 14, .8);
        });
      case _Scene.mark:
      case _Scene.card:
      case _Scene.settings:
        final mark = art.scene == _Scene.mark;
        final k = mark ? math.min(w / 90, h / 32) : math.min(w / 195, h / 86).clamp(.32, 1.32);
        final alpha = mark
            ? 0.95
            : art.scene == _Scene.settings
            ? 0.31
            : .46;
        final x = mark ? w - 43 * k : w - 60 * k;
        final y = mark ? h * .5 : h - 12 * k;
        _at(x, y, k, () {
          switch (art.ornament) {
            case Ornament.bookmark || Ornament.home || Ornament.layout || Ornament.success:
              _nib(alpha);
            case Ornament.library || Ornament.storage || Ornament.groups || Ornament.backup || Ornament.turn:
              _at(0, 0, .87, () {
                _book(-31, -12, 63, 11, green, alpha);
                _book(-36, 0, 72, 11, brass, alpha);
              }, angle: -.17);
            case Ornament.week || Ornament.calendar || Ornament.account || Ornament.warning || Ornament.ranking:
              _at(0, mark ? 0 : 8, mark ? 0.73 : 1, () => _seal(alpha), angle: -.28);
            default:
              _at(-21, mark ? 14 : 12, mark ? 0.42 : .6, () => _quill(alpha), angle: -.09);
          }
        });
    }
  }

  void _rules(double w, double h, Color color) {
    for (int i = 0; i < 4; i++) {
      final y = h - 2 - i * 1.8;
      _stroke(
        Path()
          ..moveTo(0, y)
          ..quadraticBezierTo(w * .37, y - 10, w * .56, y - 2)
          ..lineTo(w, y + 1),
        color.withValues(alpha: .19),
        .75,
      );
    }
  }

  void _nib(double a) {
    final c = ink.withValues(alpha: a);
    _stroke(
      Path()
        ..moveTo(-38, 0)
        ..lineTo(-16, 0)
        ..moveTo(16, 0)
        ..lineTo(38, 0),
      brass.withValues(alpha: a * .72),
    );
    _box(-11, -13, 22, 5, c, 1);
    _fill(
      Path()
        ..moveTo(-7, -7)
        ..lineTo(-9, 2)
        ..lineTo(0, 14)
        ..lineTo(9, 2)
        ..lineTo(7, -7)
        ..close(),
      c,
    );
    _oval(0, 0, 2.1, 2.1, art.style.paper(dark));
    _box(-.55, 0, 1.1, 13, art.style.paper(dark));
  }

  void _seal(double a) {
    final c = dark ? const Color(0xffc36442) : wax;
    final path = Path();
    for (int i = 0; i < 64; i++) {
      final t = i * math.pi / 32;
      final r = 18 + math.sin(t * 7) + .65 * math.sin(t * 3);
      final p = Offset.fromDirection(t, r);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    _fill(path, c.withValues(alpha: a));
    canvas.drawCircle(Offset.zero, 13.5, art._pen(gold, a * .92));
    _stroke(
      Path()
        ..moveTo(-5, 7)
        ..lineTo(1, -7)
        ..lineTo(7, -7)
        ..lineTo(6, -4)
        ..moveTo(-2, 0)
        ..lineTo(3, 0)
        ..moveTo(-8, 7)
        ..lineTo(-2, 7)
        ..moveTo(-3, -7)
        ..lineTo(1, -7),
      cream.withValues(alpha: a),
      1.4,
    );
  }

  void _quill(double a) {
    _fill(
      Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(8, -10, 11, -29)
        ..quadraticBezierTo(9, -46, 31, -59)
        ..lineTo(22, -44)
        ..lineTo(37, -62)
        ..quadraticBezierTo(53, -77, 76, -77)
        ..quadraticBezierTo(60, -69, 59, -59)
        ..lineTo(44, -51)
        ..lineTo(57, -54)
        ..quadraticBezierTo(42, -33, 30, -30)
        ..lineTo(40, -31)
        ..quadraticBezierTo(24, -18, 12, -19)
        ..close(),
      ink.withValues(alpha: a),
    );
    final line = Path()
      ..moveTo(-7, 10)
      ..quadraticBezierTo(30, -53, 66, -72);
    for (int i = 0; i < 8; i++) {
      line
        ..moveTo(11 + i * 5, -20 - i * 5.9)
        ..relativeLineTo(2, -12)
        ..relativeMoveTo(-1, 12)
        ..relativeLineTo(13, -5);
    }
    _stroke(line, art.style.paper(dark).withValues(alpha: a), 1.25);
  }

  void _inkwell(double x, double y, double a) {
    _at(x, y, .76, () {
      _quill(a);
      _box(-13, -9, 26, 21, ink.withValues(alpha: a), 5);
      _box(-9, -13, 18, 6, brass.withValues(alpha: a), 1);
      _box(-8, -6, 3, 9, cream.withValues(alpha: a * .66));
    });
  }

  void _book(double x, double y, double w, double h, Color color, [double a = 1]) {
    _box(x, y, w, h, color.withValues(alpha: a), 2);
    for (final u in [6.0, 9.0, w - 10, w - 7]) {
      _box(x + u, y + 1, 1.4, h - 2, gold.withValues(alpha: a));
    }
    _box(x + 2, y, w - 4, 1, cream.withValues(alpha: .55 * a));
    _box(x + 2, y + h - 2, w - 4, 2, shadow.withValues(alpha: .51 * a));
    _box(x + w * .37, y + h * .42, w * .26, h * .17, gold.withValues(alpha: .71 * a));
  }

  void _letter(double a) {
    _box(-65, -17, 130, 37, cream.withValues(alpha: a), 2);
    _stroke(
      Path()
        ..moveTo(-65, -16)
        ..lineTo(0, 7)
        ..lineTo(65, -16),
      wood.withValues(alpha: a),
    );
    _at(0, 5, .63, () => _seal(a));
  }

  void _ticket() {
    _box(-94, -56, 184, 140, dark ? const Color(0xffcbb498) : const Color(0xffffecc4), 3);
    for (int i = 0; i < 8; i++) {
      _box(-84, -30 + i * 16, 162, .8, wood.withValues(alpha: .65));
    }
    _box(-74, -42, 96, 4, wood);
    for (int i = 0; i < 6; i++) {
      _box(-70 + i * 14, -6, 9, 5, wax.withValues(alpha: .66));
    }
    _at(55, 22, 1.32, () => _seal(1));
  }

  void _page(double w, double inset) {
    final center = _Folio.center(w);
    final slide = 1 - art.enter;
    final objects = art.layer == _HomeLayer.objects;
    switch (art.ornament) {
      case Ornament.home:
      case Ornament.library:
      case Ornament.footprints:
      case Ornament.settings:
        canvas.translate(0, -338);
        final floor = 338 + inset;
        if (!objects) {
          switch (art.ornament) {
            case Ornament.home:
              _attic(w, center, floor);
            case Ornament.library:
              _rotunda(w, center, floor);
            case Ornament.footprints:
              _mapRoom(w, center, floor);
            default:
              _workshop(w, center, floor);
          }
          // 远景从纸面逐渐显影，桌沿以下再淡回纸色，近景单独保留原色。
          final paper = art.style.paper(dark);
          _wash(
            Rect.fromLTRB(0, -238, w, 248),
            [paper.withAlpha(0), paper.withAlpha(127), paper.withAlpha(132), paper.withAlpha(113)],
            stops: const [0, .39, .65, 1],
          );
          _wash(Rect.fromLTRB(0, 248, w, floor), [paper.withAlpha(113), paper.withAlpha(162), paper.withAlpha(224)]);
        }
        if (art.layer != _HomeLayer.room) {
          switch (art.ornament) {
            case Ornament.home:
              _writingDesk(center);
            case Ornament.library:
              _readingDesk(center);
            case Ornament.footprints:
              _journal(center);
            default:
              _tools(center);
          }
        }
        if (art.layer == null) _still(w, center, art.ornament);
      case Ornament.login:
        _at(center - 79 - 83 * slide, -3, .81, () => _book(-51, -22, 94, 20, green, .66));
        _at(0, 69 * art.approach, 1, () => _window(center));
        art._glow(canvas, Offset(center, -84), 125, gold.withValues(alpha: .65 * art.enter));
        _at(center + 46 * slide, -16 + 38 * slide, 1.21, _lamp, angle: art.sway * .05);
        _box(0, -7, w, 7, wood);
        _box(0, -8, w, 1, gold);
      case Ornament.series:
        _book(center - 137, -18 + 18 * art.approach, 274, 17, green);
        _at(center, -19, .96, () => _town(.16 + .84 * art.enter));
      case Ornament.groups:
        for (int i = 0; i < 10; i++) {
          final appear = _beat(art.arrival, i * .047, .47 + i * .047);
          _spine(center - 136 + i * 27, 0, 26, (72 + 54 * math.sin(i * .34) + i % 3 * 12) * (.28 + .72 * appear), i, .86);
        }
        _book(center - 47 + 80 * slide, -4, 164, 24, green);
      case Ornament.detail:
        _at(w * .32 - 104 * slide, -42 + 60 * slide, 1.45, () => _letter(.63), angle: -.21 - .28 * slide);
        _at(w - 99 + 62 * slide, -44 - 62 * slide, .82, () => _quill(.92), angle: -.55 + .43 * art.enter);
        _inkwell(w - 104 + 62 * art.approach, -23, .87);
        final shelf = -79 + 79 * art.approach;
        _book(w * .28 - 58, shelf, 118, 14, green);
        _at(w * .28, shelf - 2, .72, () => _cat(blink: math.pow(math.sin(math.pi * art.enter), 8).toDouble()));
        _rules(w, 6, brass);
      case Ornament.search:
        _rules(w, -9, brass);
        for (int i = 0; i < 4; i++) {
          final draw = _beat(art.arrival, .12 + i * .07, .63 + i * .07);
          _at(w * .32, -27 - (63 - i * 15) * draw, .97, _card, angle: (-.22 + i * .083) * draw);
        }
        _box(w * .32 - 64, -54, 130, 54, wood, 5);
        _box(w * .32 - 50, -46, 100, 38, brass, 3);
        _box(w * .32 - 17, -33, 34, 8, shadow, 2);
        _at(w * .63 + 90 * slide, -39, 1.24, () => _letter(.47), angle: -.17);
        final p = Offset(w * (.36 + .38 * art.enter), -66 + 24 * art.sway);
        canvas.drawCircle(p, 29, Paint()..color = green.withAlpha(38));
        canvas.drawArc(Rect.fromCircle(center: p, radius: 24), 3.75, .91, false, art._pen(cream, .86, 3));
        canvas.drawCircle(p, 31, art._pen(brass, .82, 4));
        canvas.drawLine(p + const Offset(23, 23), p + const Offset(63, 63), art._pen(ink, .68, 9));
      case Ornament.local:
        _rules(w, -10, brass);
        _at(w * .24 - 64 * slide, -6, .68, _lamp);
        _at(w * .72 + 94 * art.approach, -37, 1.2, () {
          _book(-65, -5, 128, 21, green, .66);
          _book(-70, -24, 125, 18, wax, .63);
          _at(0, -25, 1, () => _cat(awake: 1 - art.enter, tailLift: art.sway.abs()));
        });
      case Ornament.calendar:
        _rules(w, -7, brass);
        _book(w * .49, -24 + 28 * art.approach, 162, 24, wax);
        final watch = w * .57 + 93 * slide;
        for (int i = 0; i < 22; i++) {
          _oval(watch + 3 * i, -89 - 44 * math.sin(i * .15) + 15 * art.sway, 3, 2, brass);
        }
        _at(watch, -53, .89, () => _clock(47, 6.28 * art.enter), angle: .15 + slide * 1.9);
        _at(w * .37 - 79 * slide, -28 + 34 * slide, .98, _card, angle: -.21 - slide * .34);
      case Ornament.history:
        _rules(w, -4, brass);
        _at(w * .51, -61 + 65 * art.approach, .95, () {
          canvas.translate(13, -270);
          _journal(0);
        });
        _at(w * .68 + 73 * slide, -9, 1.12, _ticket, angle: -.23);
        _inkwell(w * .21, -21, .64);
        _at(w * .4 + 63 * (1 - art.enter), -39 - 57 * (1 - art.enter), .92, () => _photo(1), angle: .17 + art.sway);
      case Ornament.analysis:
        _at(center + 55 + 52 * slide, -151 + 100 * slide, .84, () {
          _imprint(48 + 119 * art.enter);
          _box(-74, -11, 148, 29, brass, 9);
          _box(-71, -4, 142, 6, gold);
          _box(-7, -68, 14, 58, wood, 5);
        }, angle: .44);
        _inkwell(center - 96 - 68 * art.approach, -20, .91);
      default:
        _rules(w, -9, brass);
        for (final (x, y, r) in [(w - 60, -28.0, 52.0), (w - 137, -47.0, 31.0), (w - 96, -99.0, 24.0)]) {
          final p = Offset(x, y);
          for (final radius in [r, r * .68, r * .32]) {
            canvas.drawCircle(p, radius, art._pen(brass, .44, 1.7));
          }
          for (int i = 0; i < 18; i++) {
            final delta = Offset.fromDirection(i * math.pi / 9);
            canvas.drawLine(p + delta * r, p + delta * (r + 4), art._pen(brass, .50, 4));
          }
        }
    }
  }

  void _window(double x) {
    canvas.save();
    canvas.translate(x, -84);
    _box(-85, -112, 170, 165, dark ? const Color(0xff273346) : const Color(0xfff3c379));
    _oval(0, -112, 85, 85, dark ? const Color(0xff273346) : const Color(0xfff3c379));
    art._glow(canvas, const Offset(0, -68), 99, cream.withValues(alpha: dark ? 0.19 : .87));
    const p = Offset(0, -112);
    for (int i = 0; i <= 10; i++) {
      canvas.drawLine(p, p + Offset.fromDirection(math.pi + i * math.pi / 10, 85), art._pen(brass, .92, 2));
    }
    for (final r in [88.0, 94.0]) {
      canvas.drawArc(Rect.fromCircle(center: p, radius: r), math.pi, math.pi, false, art._pen(wood, 1, 7));
    }
    for (final dx in [-90.0, -43.0, 0.0, 43.0, 90.0]) {
      _box(dx - 3, -112, 6, 165, wood);
    }
    _box(-94, -114, 188, 6, wood);
    _box(-94, -42, 188, 5, wood);
    _box(-102, 48, 204, 10, wood);
    for (final dx in [-94.0, 83.0]) {
      _box(dx, -112, 12, 169, shadow);
      _box(dx + 3, -112, 2, 169, gold.withValues(alpha: .49));
    }
    canvas.restore();
  }

  void _spine(double x, double y, double width, double h, int i, double alpha) {
    final color = [wax, green, wood, shadow, const Color(0xffac7946)][i % 5];
    _box(x, y - h, width - 1, h, color.withValues(alpha: alpha), 1.3);
    _box(x + 1, y - h, 1, h, cream.withValues(alpha: .32 * alpha));
    for (final dy in [h - 6, 8.0, 11.0]) {
      _box(x + 1, y - dy, width - 3, 1, gold.withValues(alpha: .84 * alpha));
    }
    _box(x + width * .3, y - h * .65, width * .4, h * .18, cream.withValues(alpha: .48 * alpha));
  }

  void _lantern(double x, double swing) {
    _at(x, 75, 1, () {
      canvas.translate(0, 116);
      _box(-1, -116, 2, 97, shadow);
      art._glow(canvas, Offset.zero, 81, gold.withValues(alpha: .81));
      _fill(
        Path()
          ..moveTo(-21, -10)
          ..lineTo(0, -25)
          ..lineTo(21, -10)
          ..lineTo(14, 16)
          ..lineTo(0, 25)
          ..lineTo(-14, 16),
        shadow,
      );
      _fill(
        Path()
          ..moveTo(-16, -7)
          ..lineTo(16, -7)
          ..lineTo(10, 13)
          ..lineTo(0, 18)
          ..lineTo(-10, 13),
        cream,
      );
      _box(-1, -7, 2, 25, wood);
      _oval(0, 27, 3, 3, gold);
    }, angle: swing);
  }

  void _lamp() {
    art._glow(canvas, const Offset(0, -85), 148, gold.withValues(alpha: dark ? 0.51 : .29));
    _oval(0, 1, 40, 8, shadow);
    _oval(0, -3, 38, 7, brass);
    _oval(0, -6, 30, 6, shadow);
    _box(-3, -129, 6, 124, shadow);
    _box(-1, -119, 2, 114, gold);
    _oval(0, -11, 10, 10, wood);
    _stroke(
      Path()
        ..moveTo(-40, -135)
        ..lineTo(-40, -125)
        ..quadraticBezierTo(-40, -115, -29, -115)
        ..lineTo(28, -115)
        ..quadraticBezierTo(40, -115, 40, -126)
        ..lineTo(40, -135),
      brass,
      4,
    );
    _box(32, -134, 1, 55, gold);
    _oval(32, -79, 3, 3, gold);
    _fill(
      Path()
        ..moveTo(-46, -130)
        ..lineTo(-99, -10)
        ..quadraticBezierTo(0, 15, 114, -5)
        ..lineTo(46, -130),
      cream.withValues(alpha: dark ? 0.12 : .08),
    );
    canvas.drawPath(
      Path()
        ..moveTo(-52, -130)
        ..quadraticBezierTo(-55, -170, -33, -170)
        ..lineTo(33, -170)
        ..quadraticBezierTo(55, -170, 52, -130),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xff184032), Color(0xff398f73), Color(0xff20664f), Color(0xff11392f)],
        ).createShader(const Rect.fromLTWH(-52, -170, 104, 40)),
    );
    _oval(0, -130, 52, 6, shadow);
    _oval(0, -130, 50, 4.6, cream);
    _oval(0, -129, 33, 2.8, const Color(0xfffffce3));
    _stroke(
      Path()
        ..moveTo(-43, -157)
        ..quadraticBezierTo(-40, -165, -33, -165)
        ..lineTo(22, -165),
      const Color(0xffb4df9a),
      1.8,
    );
  }
}

/// 书口和缎带跟随飞行中的封面旋转，始终画在封面背后。
class FolioBookEdge extends CustomPainter {
  final double t;
  final BorderRadius corners;
  const FolioBookEdge(this.t, this.corners);

  @override
  void paint(Canvas canvas, Size size) {
    if (t == 0 || t == 1) return;
    final lift = math.sin(math.pi * t);
    final unit = (size.width / 120).clamp(.65, 1.45);
    final edge = corners.toRRect(Offset.zero & size);
    final paint = Paint();
    // 纸页错开露出细线，最底层为胡桃色封底。
    for (final (depth, color) in const [
      (7.0, Color(0xff623322)),
      (5.8, _Folio.gold),
      (4.7, _Folio.cream),
      (2.8, Color(0xffbf8950)),
      (2.0, Color(0xffffefcb)),
    ]) {
      canvas.drawRRect(edge.shift(const Offset(.64, 1) * (depth * lift * unit)), paint..color = color);
    }

    // 书签从下沿探出，尾端比书身晚半拍回摆。
    canvas.save();
    canvas.translate(size.width * .73, size.height);
    canvas.scale(unit * lift);
    final swing = math.sin(t * math.pi * 2 - .65) * 10;
    final ribbon = Path()
      ..moveTo(-6, -2)
      ..cubicTo(-7, 11, swing - 8, 16, swing - 6, 34)
      ..relativeLineTo(6, -5)
      ..relativeLineTo(6, 5)
      ..cubicTo(swing + 4, 16, 5, 11, 6, -2)
      ..close();
    canvas.drawPath(ribbon, paint..color = _Folio.wax);
    canvas.drawPath(
      ribbon,
      paint
        ..color = _Folio.gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = .8,
    );
    canvas.drawPath(
      Path()
        ..moveTo(swing, 19)
        ..relativeLineTo(2.5, 4)
        ..relativeLineTo(-2.5, 4)
        ..relativeLineTo(-2.5, -4)
        ..close(),
      paint..style = PaintingStyle.fill,
    );
    canvas.restore();

    for (var i = 0; i < 7; i++) {
      final distance = unit * (10 + i * 7 % 18 + 9 * lift);
      final x = i.isEven ? -distance : size.width + distance;
      final y = size.height * (.96 - .11 * i - .25 * t);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(i + 3 * t);
      canvas.scale(unit * lift);
      canvas.drawRect(
        const Rect.fromLTWH(-1.7, -2.8, 3.4, 5.6),
        paint..color = i.isEven ? _Folio.gold : const Color(0xffb77a33),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(FolioBookEdge old) => old.t != t || old.corners != corners;
}
