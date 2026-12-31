part of 'landscape.dart';

/// 书页贴近镜头时换景。书架和窗景只做合成变换，逐帧绘制的部分留给猫、书和吊灯。
Widget _folioStage(_Scenery art, _Cut cut, double t, Widget a, Widget b, Widget frontA, Widget frontB) {
  final reveal = _beat(t, .38, .62);
  final zoom = switch (cut) {
    _Cut.homeLibrary => .12,
    _Cut.homeFootprints => .1,
    _Cut.libraryFootprints => .11,
    _ => .12,
  };
  final push = _beat(t, .15, .53);
  final pull = 1 - _beat(t, .45, .91);
  return Stack(
    fit: StackFit.expand,
    children: [
      ..._crossfadeScene(
        art,
        reveal,
        Stack(
          fit: StackFit.expand,
          children: [
            Transform.scale(alignment: const Alignment(.65, .64), scale: 1 + zoom * push, child: a),
            FractionalTranslation(
              translation: Offset(-.11 * push, .05 * push),
              child: Transform.scale(scale: 1 + .08 * push, alignment: Alignment.bottomCenter, child: frontA),
            ),
          ],
        ),
        Stack(
          fit: StackFit.expand,
          children: [
            Transform.scale(scale: 1 + zoom * pull, alignment: const Alignment(0, .63), child: b),
            FractionalTranslation(translation: Offset(-.09 * pull, 0), child: frontB),
          ],
        ),
      ),
      CustomPaint(painter: _FolioStory(art, cut, t)),
    ],
  );
}

class _FolioStory extends CustomPainter {
  final _Scenery art;
  final double t;
  final _Cut cut;
  const _FolioStory(this.art, this.cut, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final k = _Folio.scale(size, art.bottomInset);
    if (k <= 0) return;
    final w = size.width / k;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(0, size.height - art.bottomInset - 338 * k);
    canvas.scale(k);
    _Folio(art, canvas)._transition(w, _Folio.center(w), cut, t);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FolioStory old) => old.cut != cut || old.t != t || art.shouldRepaint(old.art);
}

extension _FolioMotion on _Folio {
  void _story(double w, double x, double t) {
    final lift = _beat(t, .245, .485);
    final land = _beat(t, .515, .81);
    final flight = lift - land;
    final paw = _beat(t, .06, .15) - _beat(t, .16, .24);
    final settle = math.sin(math.pi * _beat(t, .84, .96));
    final awake = _beat(t, 0, .14);

    _paperFan(x, t);
    // 前爪先触台，肩膀继续向前压，后腿和尾巴依次收回。
    final crouch = _beat(t, .10, .19) - _beat(t, .19, .26);
    final takeoff = ((t - .20) / .29).clamp(0.0, 1.0);
    final fall = ((t - .51) / .255).clamp(0.0, 1.0);
    final reach = _beat(t, .56, .75);
    final contact = _beat(t, .765, .85);
    final hind = _beat(t, .72, .895);
    final liftHip = 28 * (_beat(t, .57, .735) - _beat(t, .77, .89));
    final airborne = _beat(t, .19, .33) * (1 - hind);
    final tail = .22 * awake + .76 * airborne + .40 * math.sin(math.pi * _beat(t, .81, 1));
    final catX =
        x +
        9 -
        77 * _beat(t, .20, .39) +
        260 * _beat(t, .38, .56) -
        65 * _beat(t, .56, .77) -
        21 * contact +
        4 * _beat(t, .86, 1);
    final catY = 242 - 145 * takeoff * (2 - takeoff) + 185 * fall * fall + 20 * contact + 3 * hind;
    _at(catX, catY, 1.03 - .26 * _beat(t, .35, .64), () {
      _cat(
        awake: awake,
        paw: paw,
        leap: airborne,
        tailLift: tail,
        hip: liftHip,
        stretch: reach - contact,
        compress: crouch + settle,
        landing: reach,
      );
    }, angle: .31 * math.sin(math.pi * takeoff));

    if (lift < 1) {
      _at(x + 136 - 213 * lift, 322 + 47 * lift, .62 * (1 - lift), () => _letter(1), angle: .18 + .22 * lift);
    }
    final sweep = _beat(t, .39, .63);
    final focus = Offset(x - 52 + 85 * lift - 94 * sweep + 49 * land, 311 - 62 * lift + 51 * land - 4 * settle);
    // 书页展开已占据较大面积，夜间少推近一些，保留周围的暗部。
    final zoom = 1 + (math.min(w / 186, dark ? 1.27 : 1.49) - 1) * flight;
    if (flight > 0) {
      art._glow(canvas, Offset(x, 151), 132, _Folio.gold.withValues(alpha: flight * .28));
    }
    _at(focus.dx, focus.dy, zoom, () {
      _binding(t, flight, paw);
    }, angle: -.075 - .22 * math.sin(lift * math.pi) + .075 * land + .09 * math.sin(land * math.pi));

    final spark = math.sin(math.pi * _beat(t, .115, .30));
    if (spark > 0) {
      art._glow(canvas, Offset(x - 48, 258), 28, _Folio.gold.withValues(alpha: spark));
      art._star(canvas, Offset(x - 48, 258), 13 * spark, _Folio.cream);
    }
    if (t > .19 && t < 1) {
      final wind = (t - .19) / .81;
      for (int i = 0; i < 19; i++) {
        final drift = (i * 2.4 + 3.6 * wind);
        final r = 32 + wind * (77 + i % 6 * 22);
        final center = Offset(x + math.cos(drift) * r, 234 - 120 * wind + math.sin(drift) * r * .64);
        art._star(canvas, center, (2.2 + i % 4) * math.sin(wind * math.pi), i.isEven ? _Folio.gold : _Folio.cream);
      }
    }
  }

  // 封面与内页绕同一条书脊转动。横向投影过零后，内页露出背面。
  void _binding(double t, double flight, double paw) {
    final spread = _beat(t, .26, .60);
    final height = 49 + 49 * flight + 7 * spread;
    canvas.save();
    canvas.scale(1, height / 100);
    _pageBlock(1);
    _pageLeaf(1, 0, true);
    if (spread < 1) {
      final angle = spread * math.pi;
      canvas.save();
      canvas.transform(
        (Matrix4.identity()
              ..setEntry(0, 0, math.cos(angle))
              ..setEntry(1, 0, -.74 * math.sin(angle)))
            .storage,
      );
      _box(-2, -103, 83, 106, _Folio.green, 3);
      for (final d in [4.0, 7.0]) {
        _stroke(Path()..addRect(Rect.fromLTRB(d, -101 + d, 79 - d, -d)), _Folio.gold, 1);
      }
      for (final y in [-87.0, -80.0, -22.0, -15.0]) {
        _box(-1, y, 9, 2.6, _Folio.gold);
      }
      canvas.drawCircle(const Offset(41, -52), 18, art._pen(_Folio.gold, .94, 1.4));
      art._star(canvas, const Offset(41, -52), 14, _Folio.cream);
      canvas.restore();
    }
    if (spread >= .5) {
      final extent = -math.cos(spread * math.pi);
      _pageBlock(-extent);
    }
    for (var i = 0; i < 5; i++) {
      final p = _beat(t, .30 + i * .043, .61 + i * .043);
      if (p == 0 || p == 1 && i != 0) continue;
      _pageLeaf(math.cos(p * math.pi), math.sin(p * math.pi), i.isEven);
    }
    final flick = math.sin(math.pi * _beat(t, .72, 1));
    final y = -132 + 31 * paw + 105 * _beat(t, .17, .45);
    _fill(
      Path()
        ..moveTo(5, y)
        ..quadraticBezierTo(18 - 10 * flight, y + 39, 14, y + 60)
        ..lineTo(9 + flick * 7, y + 54)
        ..lineTo(4 + flick * 5, y + 61)
        ..quadraticBezierTo(10, y + 34, -2, y),
      _Folio.wax,
    );
    canvas.restore();
  }

  void _pageBlock(double side) {
    canvas.save();
    canvas.scale(side, 1);
    _box(-2, 1, 83, 12, _Folio.green, 3);
    _fill(
      Path()
        ..moveTo(0, 8)
        ..lineTo(0, -2)
        ..quadraticBezierTo(43, -21, 78, -8)
        ..lineTo(78, 7)
        ..close(),
      const Color(0xffebc081),
    );
    for (final y in [2.0, 5.0]) {
      _stroke(
        Path()
          ..moveTo(0, y)
          ..quadraticBezierTo(43, y - 9, 78, y - 4),
        _Folio.cream,
        1.3,
      );
    }
    canvas.restore();
  }

  void _pageLeaf(double side, double curl, bool printLines) {
    final edge = 78 * side, rise = 60 * curl;
    final sheet = Path()
      ..moveTo(0, 1)
      ..quadraticBezierTo(edge * .55, -19 - rise, edge, -7 - rise)
      ..lineTo(edge * .91, -95 - rise)
      ..quadraticBezierTo(edge * .58, -106 - rise, 0, -92)
      ..close();
    canvas.drawPath(
      sheet,
      Paint()
        ..shader = LinearGradient(
          begin: side < 0 ? Alignment.centerRight : Alignment.centerLeft,
          end: side < 0 ? Alignment.centerLeft : Alignment.centerRight,
          colors: [const Color(0xffd5a46a), const Color(0xffffedc2), dark ? _Folio.cream : const Color(0xfffff5da)],
          stops: const [0, .16, 1],
        ).createShader(Rect.fromLTWH(side < 0 ? -78 : 0, -160, 78, 170)),
    );
    _stroke(sheet, brass, .85);
    if (!printLines) return;
    for (int i = 0; i < 10; i++) {
      final y = -77 + i * 6.1;
      _stroke(
        Path()
          ..moveTo(edge * .14, y - 3 - rise * .24)
          ..quadraticBezierTo(edge * .51, y - 14 - rise * .89, edge * (i == 9 ? .56 : .80), y - 9 - rise),
        i == 0 ? _Folio.wax : wood.withValues(alpha: .65),
        i == 0 ? 2.4 : .95,
      );
    }
  }
}
