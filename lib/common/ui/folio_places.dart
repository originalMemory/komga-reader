part of 'landscape.dart';

extension _FolioPlaces on _Folio {
  static const _olive = Color(0xff536142), _teal = Color(0xff173f48);
  void _wall(double w, double bottom, Color wall, Color desk) {
    _wash(
      Rect.fromLTRB(0, -238, w, 260),
      [wall.withAlpha(0), wall.withAlpha(117), Color.lerp(wall, shadow, .37)!],
      stops: const [0, .49, 1],
    );
    _wash(Rect.fromLTRB(0, 247, w, bottom), [wood, desk, Color.lerp(desk, Colors.black, .34)!], stops: const [0, .33, 1]);
    _box(0, 242, w, 7, shadow);
    _box(0, 246, w, 1, _Folio.gold);
  }

  void _photo(int i) {
    _box(-31, -26, 65, 63, shadow.withValues(alpha: .32), 2);
    _box(-33, -29, 66, 64, _Folio.cream, 2);
    canvas.save();
    canvas.clipRect(const Rect.fromLTWH(-29, -25, 58, 49));
    _box(-29, -25, 58, 49, i == 1 ? _teal : const Color(0xff92bcad));
    _oval(11, -10, 9, 9, _Folio.gold);
    if (i == 1) {
      _at(0, 32, .22, () => _window(0));
      for (int j = 0; j < 2; j++) {
        for (int n = 0; n < 3; n++) {
          _spine((j == 0 ? -29 : 19) + n * 4, 24, 5, 35 - n * 6, n, .94);
        }
      }
    } else {
      for (int j = 0; j < 3; j++) {
        _fill(
          Path()
            ..moveTo(-32, 6 + j * 6)
            ..quadraticBezierTo(-22 + j * 20, -21 + j * 9, 32, 9 + j * 5)
            ..lineTo(32, 26)
            ..lineTo(-32, 26),
          [_olive, _Folio.green, _teal][j],
        );
      }
      if (i == 0) {
        _box(-13, -6, 8, 25, wood);
        _fill(
          Path()
            ..moveTo(-16, -6)
            ..lineTo(-9, -23)
            ..lineTo(-3, -6),
          _Folio.wax,
        );
        _oval(-9, -2, 3, 3, _Folio.cream);
      } else {
        _stroke(
          Path()
            ..moveTo(-28, 1)
            ..lineTo(28, 2),
          _Folio.cream,
        );
        _oval(-6, 9, 16, 2, _Folio.cream);
      }
    }
    canvas.restore();
    _stroke(
      Path()
        ..moveTo(-14, 29)
        ..relativeLineTo(26, 0),
      brass,
      .7,
    );
  }

  void _mapRoom(double w, double x, double bottom) {
    _wall(w, bottom, _tone(0xffbd7848, 0xff794230), _olive);
    final ribbon = Path()
      ..moveTo(x - 159, 81)
      ..cubicTo(x + 33, -53, x + 219, 53, x + 61, 128)
      ..cubicTo(x - 162, 221, x - 147, 101, x - 95, 283);
    _stroke(ribbon, shadow, 15);
    _stroke(ribbon, _Folio.wax, 13);
    _stroke(ribbon, _Folio.gold.withAlpha(135), .85);
    for (int i = 0; i < 3; i++) {
      _at(x - 97 + i * 93, 74 + 61 * math.sin(i * 4.0).abs(), 1.28, () => _photo(i), angle: i.isEven ? -.21 : .16);
    }
  }

  void _journal(double x) {
    _at(x - 13, 270, 1, () {
      _box(-114, -47, 226, 99, shadow, 8);
      for (final dx in [-108.0, 1.0]) {
        _box(dx, -43, 106, 90, _Folio.cream, 4);
        for (int i = 0; i < 8; i++) {
          _box(dx + 9, -30 + i * 9, 84, .8, brass.withValues(alpha: .42));
        }
      }
      for (int i = 0; i < 6; i++) {
        _box(-6, -36 + i * 14, 10, 4, brass, 1.8);
      }
      _at(-49, -4, 1, () => _photo(0), angle: -.14);
      _at(-37, 27, .8, () => _seal(.95));
    }, angle: -.08);
  }

  void _clock(double radius, double spin) {
    canvas.save();
    canvas.scale(radius / 100);
    for (final (r, c) in [
      (101.0, shadow),
      (97.0, _Folio.gold),
      (93.0, brass),
      (88.0, _teal),
      (82.0, _tone(0xffefd5a8, 0xff223845)),
    ]) {
      _oval(0, 0, r, r, c);
    }
    final ink = dark ? _Folio.cream : shadow;

    for (int i = 0; i < 60; i++) {
      final a = i * math.pi / 30 - math.pi / 2;
      canvas.drawLine(
        Offset.fromDirection(a, 80),
        Offset.fromDirection(a, i % 5 == 0 ? 71 : 77),
        art._pen(ink, .95, i % 5 == 0 ? 2 : 1),
      );
      if (i % 5 == 0) _oval(math.cos(a) * 63, math.sin(a) * 63, 3, 3, brass);
    }
    final now = DateTime.now();
    for (final (a, r) in [
      ((now.hour + now.minute / 60) * math.pi / 6 + .38 * math.sin(spin), 42.0),
      (now.minute * math.pi / 30 + spin, 65.0),
    ]) {
      _at(
        0,
        0,
        1,
        () => _fill(
          Path()
            ..moveTo(0, -r)
            ..lineTo(4, -10)
            ..lineTo(0, 13)
            ..lineTo(-4, -10)
            ..close(),
          ink,
        ),
        angle: a,
      );
    }
    _oval(0, 0, 7, 7, _Folio.wax);
    canvas.restore();
  }

  void _gear(double r, int teeth, double angle) {
    _at(0, 0, 1, () {
      final rim = Path()..fillType = PathFillType.evenOdd;
      for (int i = 0; i < teeth; i++) {
        for (final (p, depth) in [(-.5, -3.0), (-.30, -3.0), (-.17, 3.0), (.17, 3.0), (.30, -3.0)]) {
          final v = Offset.fromDirection((i + p) * 2 * math.pi / teeth, r + depth);
          if (i == 0 && p == -.5) {
            rim.moveTo(v.dx, v.dy);
          } else {
            rim.lineTo(v.dx, v.dy);
          }
        }
      }
      rim.close();
      rim.addOval(Rect.fromCircle(center: Offset.zero, radius: r - 10));
      final bronze = Color.lerp(brass, shadow, dark ? .32 : .12)!;
      _fill(rim, bronze);
      _stroke(rim, _Folio.gold.withValues(alpha: .64), .9);
      for (int j = 0; j < 6; j++) {
        canvas.drawLine(Offset.zero, Offset.fromDirection(j * math.pi / 3, r - 8), art._pen(bronze, .85, 4.5));
      }
      _oval(0, 0, 11, 11, _Folio.gold);
      _oval(0, 0, 6, 6, shadow);
    }, angle: angle);
  }

  void _workshop(double w, double x, double bottom) {
    _wall(w, bottom, _tone(0xffb78c60, 0xff594535), _teal);
    for (final dx in [-145.0, -28.0]) {
      _box(x + dx, 66, 16, 177, shadow, 6);
      _box(x + dx + 2, 68, 3, 171, _Folio.gold);
      _box(x + dx - 5, 57, 26, 14, brass, 3);
    }
    _box(x - 157, 86, 195, 13, wood);
    for (final dx in [-146.0, -35.0, 2.0]) {
      _oval(x + dx, 92, 5, 5, brass);
      _oval(x + dx - 1, 91, 2, 2, _Folio.gold);
    }
    _box(x - 131, 108, 103, 43, brass, 8);
    _box(x - 127, 115, 97, 5, _Folio.gold);
    _box(x - 127, 133, 97, 3, shadow);
    for (int j = 0; j < 7; j++) {
      _oval(x - 118 + j * 13, 127, 4, 2, wood);
    }
    _box(x - 167, 233, 237, 12, shadow);
  }

  void _imprint(double length) {
    final paper = Path()
      ..moveTo(-52, 0)
      ..lineTo(53, 0)
      ..cubicTo(74, length * .36, -9, length * .54, 48, length)
      ..lineTo(-56, length)
      ..cubicTo(-106, length * .54, -29, length * .36, -52, 0);
    _fill(paper, _Folio.cream);
    _stroke(paper, brass, 1.5);
    canvas.save();
    canvas.clipPath(paper);
    for (int i = 0; i < 4; i++) {
      _at(-14 * math.sin(i * 3.0) - 9, 46 + i * 41, 1, () {
        _stroke(
          Path()
            ..moveTo(0, 0)
            ..quadraticBezierTo(-8, -19, 9, -41),
          _olive,
          1.4,
        );
        for (int j = 0; j < 9; j++) {
          _at(
            0,
            -6 - j * 3,
            1,
            () => _oval(0, -8, 3.5, 10, i.isEven ? _olive : _Folio.wax),
            angle: (j.isEven ? 1 : -1) * (1.2 - j * .075),
          );
        }
      }, angle: i.isEven ? .28 : -.29);
    }
    canvas.restore();
  }

  void _tools(double x) {
    _at(x - 114, 289, 1, () {
      _gear(28, 14, .4);
      canvas.drawCircle(const Offset(39, -36), 30, Paint()..color = _Folio.cream.withValues(alpha: .25));
      canvas.drawCircle(const Offset(39, -36), 30, art._pen(_Folio.gold, 1, 6));
      canvas.drawLine(const Offset(61, -14), const Offset(89, 22), art._pen(wood, 1, 10));
    });
  }
}
