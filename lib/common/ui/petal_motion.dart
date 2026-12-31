part of 'landscape.dart';

Widget _petalStage(_Scenery art, _Cut cut, double t, Widget a, Widget b, Widget frontA, Widget frontB, _BridgeFlowers flowers) {
  final reveal = _beat(t, .26, .74);
  final sway = t == 1 ? 0.0 : math.sin(math.pi * t);
  final frame = cut == _Cut.librarySettings || cut == _Cut.settingsHome;
  Widget sky(Widget layer, double dx) => Transform.translate(
    offset: Offset(dx * (frame ? 46 : 18), 0),
    child: Transform.scale(scale: 1 + .12 * sway, alignment: Alignment.bottomCenter, child: layer),
  );
  Widget branch(Widget layer, Ornament scene, double factor) {
    final left = scene == Ornament.home;
    final dir = left ? -1.0 : 1.0;
    return Opacity(
      key: ValueKey(scene),
      opacity: factor,
      child: FractionalTranslation(
        translation: Offset(dir * (1 - factor) * .16, -.018 * sway),
        child: Transform.rotate(
          angle: dir * .095 * sway,
          alignment: left ? Alignment.bottomLeft : Alignment.bottomRight,
          child: layer,
        ),
      ),
    );
  }

  return Stack(
    fit: StackFit.expand,
    children: [
      ..._crossfadeScene(art, reveal, sky(a, -reveal), sky(b, 1 - reveal), cut),
      RepaintBoundary(child: CustomPaint(painter: _PetalWind(art, cut, t, flowers))),
      if (reveal < 1) branch(frontA, cut.a, 1 - reveal),
      if (reveal > 0) branch(frontB, cut.b, reveal),
    ],
  );
}

class _PetalWind extends CustomPainter {
  final _Scenery art;
  final _Cut cut;
  final double t;
  final _BridgeFlowers flowers;
  const _PetalWind(this.art, this.cut, this.t, this.flowers);

  // 风起前和落定后，桥、书和信笺的姿势只由所在页面决定。
  Ornament? get still => t <= .18
      ? cut.a
      : t >= .82
      ? cut.b
      : null;

  @override
  void paint(Canvas canvas, Size size) => _Petal(art, canvas, flowers).paint(size, cut: cut, t: t);

  @override
  bool shouldRepaint(_PetalWind old) {
    if (flowers != old.flowers || art.bottomInset != old.art.bottomInset) return true;
    return still == null ? old.cut != cut || old.t != t : old.still != still;
  }
}

// 桥两端的 16 朵花完全相同，随桥一起变换，只需一张局部贴图。
class _BridgeFlowers {
  static const bounds = Rect.fromLTWH(-50, -30, 100, 44);
  final double ratio;
  final bool dark;
  ui.Image? image;
  _BridgeFlowers(this.ratio, this.dark);

  void draw(_Petal garden) {
    if (image == null) {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)
        ..scale(ratio)
        ..translate(-bounds.left, -bounds.top);
      _Petal(garden.art, canvas)._bridgeFlowers();
      final picture = recorder.endRecording();
      image = picture.toImageSync((bounds.width * ratio).ceil(), (bounds.height * ratio).ceil());
      picture.dispose();
    }
    garden.c.drawImageRect(image!, Offset.zero & (bounds.size * ratio), bounds, Paint()..filterQuality = FilterQuality.medium);
  }
}

extension _FlowerLetter on _Petal {
  void _wind(double w, double x, _Cut? cut, double t) {
    final from = cut?.a ?? art.ornament, to = cut?.b ?? from;
    final p = _beat(t, .18, .82);
    final peak = p == 1 ? 0.0 : math.sin(p * math.pi);
    double weight(Ornament page) => from == page
        ? 1 - p
        : to == page
        ? p
        : 0;
    final pond = weight(Ornament.home), shelf = weight(Ornament.library);
    final mail = weight(Ornament.footprints), window = weight(Ornament.settings);
    final letter = cut == _Cut.libraryFootprints, pendant = cut == _Cut.footprintsSettings;
    final wind = peak * math.sin(t * math.pi * 2);
    final volume = Offset(x - 70, -54), note = Offset(x - 38, -85);
    // 桥和窗共用左右两段三次曲线。上半圈拉平成为桥栏，余下的圆弧向水中收起。
    final frame = pond + window;
    if (frame > 0) {
      final b = pond / frame, k = math.min(w / 450, 1.12);
      final center = Offset.lerp(Offset(x - 63, -114), Offset(x + 27, -47), b)!;
      at(center, () {
        if (b > .1) {
          final u = _beat(b, .1, 1);
          at(Offset.zero, () {
            c.scale(1, u);
            _stoneBridge();
          }, scale: k);
        }
        for (final d in [0.0, 5.0, 12.0]) {
          final r = 136 + d, rx = r + (147 * k - r) * b;
          final ry = r + (k * (69.5 + d * 1.5) - r) * b;
          for (final sign in [-1.0, 1.0]) {
            c.save();
            c.scale(sign, 1);
            final arc = Path()
              ..moveTo(0, -ry)
              ..cubicTo(rx * (.552 - .219 * b), -ry, rx * (1 - b / 3), -ry * (.552 + .115 * b), rx, 0);
            c.drawPath(arc, pen(stem, .61 * (1 - b), d == 5 ? 4 : 1));
            if (b < 1) {
              c.drawArc(
                Rect.fromLTRB(-rx, -ry, rx, ry),
                0,
                (1 - b) * math.pi / 2,
                false,
                pen(stem, .61 * (1 - b), d == 5 ? 4 : 1),
              );
            }
            c.restore();
          }
        }
      }, scale: frame);
    }
    if (pond > 0) {
      for (var i = 0; i < 8; i++) {
        final pos = Offset(x - 149 + i * 38.0 + peak * 54 + math.sin(i * 4) * 16, -16 - 14 * math.cos(i * 2.63));
        _drift(c, pos, pond * .74, .17 * i, art.rose);
      }
    }
    if (shelf > 0) at(volume + Offset(0, (1 - shelf) * 62), () => _volume(shelf), scale: shelf);
    if (mail > 0) at(note + Offset(-42 * peak, 18 * peak), _letters, scale: mail, angle: -.17 + .23 * wind);
    final bookmark = Offset(x - 38, -92);
    final jewel = Offset(x - 104, -139);
    final hanging = pendant ? Offset.lerp(bookmark, jewel, p)! + Offset(39 * wind, -41 * peak) : jewel;
    if (window > 0) {
      final hook = Offset(jewel.dx, -238);
      c.drawLine(hook, hanging, pen(green, window * .77, 1.3));
    }
    if (letter) {
      at(
        Offset.lerp(volume, bookmark, p)! + Offset(32 * wind, -83 * peak),
        () => _marker(1, wind),
        angle: .22 + .43 * wind,
        scale: p + .79 * peak,
      );
    } else if (pendant) {
      at(hanging, () => _marker(1 - p, wind), angle: .22 * (1 - p) + .43 * wind);
    } else {
      at(bookmark, () => _marker(1, wind), scale: mail, angle: .22);
      at(jewel, () => _marker(0, wind), scale: window, angle: .19 * wind);
    }
    if (peak <= 0) return;
    switch (cut) {
      case _Cut.homeFootprints:
        final center = Offset(x + 21, -40 - p * 34);
        for (var i = 0; i < 3; i++) {
          final u = _beat(t, .1 + i * .09, .79 + i * .06);
          c.drawOval(
            Rect.fromCenter(center: center, width: 34 + 338 * u, height: 7 + 81 * u),
            pen(stem, peak * (1 - u) * .8, 1.6),
          );
        }
      case _Cut.librarySettings:
        at(Offset(x + 171, -183), () => raceme(Offset.zero, 142, .85), angle: .87 * p - .37, scale: peak);
      default:
        break;
    }
    final shade = Color.lerp(_tint(from), _tint(to), p)!;
    for (var i = 0; i < 10; i++) {
      final u = _beat(t, .04 + i * .023, .75 + i * .025);
      final dx = -165 + u * 342 + i % 3 * 19;
      final dy = -205 + u * 173 + math.sin(i * 2.4 + u * 5) * 37;
      _drift(c, Offset(x + dx, dy), peak * (.72 + i % 4 * .16), i + u * 4, shade);
    }
  }

  Color _tint(Ornament scene) => switch (scene) {
    Ornament.library => tone(0xffae8cc6, 0xffdbc4ef),
    Ornament.settings => const Color(0xfffff4d9),
    Ornament.footprints => honey,
    _ => art.rose,
  };

  void _volume(double open) {
    for (final side in [-1, 1]) {
      c.save();
      c.scale(side * (.36 + .64 * open), 1);
      final page = Path()
        ..moveTo(0, -43)
        ..quadraticBezierTo(21, -56, 58, -49)
        ..lineTo(86, -8)
        ..quadraticBezierTo(30, -14, 0, 0)
        ..close();
      c.drawPath(page.shift(const Offset(0, 6)), fill(plum));
      for (final dy in [4.0, 2.0, 0.0]) {
        final sheet = page.shift(Offset(0, dy));
        c.drawPath(sheet, wash(-54, 0, [paper, Color.lerp(paper, honey, .19)!]));
        c.drawPath(sheet, pen(stem, .56, .8));
      }
      for (var i = 0; i < 6; i++) {
        final y = i * 5.4;
        c.drawPath(
          Path()
            ..moveTo(9, y - 39)
            ..quadraticBezierTo(23, y - 45, 49 + y * .43, y - 42),
          pen(stem, .33, .67),
        );
      }
      c.restore();
    }
    c.drawPath(
      Path()
        ..moveTo(0, -43)
        ..cubicTo(22, -29, 4, -4, 28, 7)
        ..lineTo(18, 6)
        ..cubicTo(-1, 0, 11, -29, -4, -41),
      fill(art.ink, .85),
    );
  }

  void _letters() {
    for (final i in [0, 1]) {
      at(Offset(-32 + i * 47, -21 + i * 38), () {
        final rect = RRect.fromRectAndRadius(const Rect.fromLTWH(-77, -44, 154, 88), const Radius.circular(3));
        c.drawRRect(rect.shift(const Offset(1, 4)), fill(stem, .09));
        c.drawRRect(rect, wash(-44, 44, [paper, Color.lerp(paper, honey, .15)!]));
        c.drawRRect(rect, pen(stem, .34));
        if (i == 1) {
          c.drawPath(
            Path()
              ..moveTo(-76, -43)
              ..lineTo(0, 14)
              ..lineTo(76, -43)
              ..moveTo(-76, 43)
              ..lineTo(-15, 4)
              ..moveTo(76, 43)
              ..lineTo(15, 4),
            pen(stem, .37),
          );
        } else {
          for (var j = 0; j < 7; j++) {
            c.drawLine(Offset(-58, -29 + j * 9), Offset(45, -29 + j * 9), pen(stem, .27, .7));
          }
        }
      }, angle: i == 0 ? -.16 : .18);
    }
  }

  void _marker(double tag, double wind) {
    final jade = tone(0xff789c8d, 0xff8eb2a7);
    final cord = Color.lerp(jade, honey, tag)!;
    final h = 18 + 34 * tag;
    final shape = RRect.fromRectAndRadius(Rect.fromLTRB(-18, -h, 18, h), Radius.circular(18 - 14 * tag));
    c.drawRRect(shape, fill(Color.lerp(jade, paper, tag)!));
    c.drawRRect(shape, pen(cord, 1, 1.4));
    if (tag > 0) {
      at(Offset.zero, () {
        c.drawPath(
          Path()
            ..moveTo(-7, 31)
            ..quadraticBezierTo(5, 6, 3, -24),
          pen(green, .87, 1.5),
        );
        leaf(const Offset(0, 12), -.72, 17, .85);
        leaf(const Offset(3, -3), .72, 13, .84);
        osmanthus(const Offset(-2, -11), 6, .9);
        osmanthus(const Offset(4, -22), 7, 1);
        osmanthus(const Offset(9, -12), 4, .82);
      }, scale: tag);
    }
    if (tag < 1) {
      for (var i = 0; i < 6; i++) {
        at(Offset.zero, () => oval(0, -7, 3.8, 7, pen(paper, .76 * (1 - tag))), angle: i * math.pi / 3);
      }
    }
    final root = Offset(0, h);
    final end = root + Offset(27 * tag + 10 * wind, 16 - 14 * tag);
    c.drawPath(
      Path()
        ..moveTo(0, h)
        ..quadraticBezierTo(8 * tag, h + 12, end.dx, end.dy),
      pen(cord, 1, 1.7),
    );
    c.drawCircle(end, 4, fill(honey));
    at(end, () {
      for (var i = -4; i <= 4; i++) {
        c.drawLine(Offset(i * .31, 4), Offset(i * 1.2, 39.0 - i.abs()), pen(cord, .91, 1.32));
      }
    }, angle: wind * .39 - tag * 1.45);
  }
}

void _drift(Canvas c, Offset p, double scale, double angle, Color shade) {
  if (scale <= 0) return;
  c.save();
  c.translate(p.dx, p.dy);
  c.rotate(angle);
  c.scale(scale, scale * (.55 + .45 * math.cos(angle).abs()));
  final petal = Path()
    ..moveTo(-8, 0)
    ..cubicTo(0, -6, 10, -6, 7, 0)
    ..cubicTo(10, 5, 0, 6, -8, 0);
  c.drawPath(
    petal,
    Paint()
      ..shader = LinearGradient(colors: [shade, Color.lerp(shade, Colors.white, .69)!])
          .createShader(const Rect.fromLTWH(-8, -4, 16, 8)),
  );
  c.restore();
}

class FallingPetals extends CustomPainter {
  final double t;
  const FallingPetals(this.t);
  @override
  void paint(Canvas canvas, Size size) {
    final lift = math.sin(math.pi * t);
    for (var i = 0; i < 8; i++) {
      final u = (i + 1) / 9;
      final d = lift * (14 + 17 * math.sin(i * 2.6).abs());
      final p = Offset(i.isEven ? -d : size.width + d, size.height * (u + .31 * t - .24) + lift * math.sin(i) * 12);
      _drift(
        canvas,
        p,
        lift * (.68 + .51 * math.sin(i).abs()),
        i + t * 4,
        const [Color(0xffdb7993), Color(0xffffbe9e), Color(0xffcaa2d6)][i % 3],
      );
    }
  }

  @override
  bool shouldRepaint(FallingPetals old) => old.t != t;
}
