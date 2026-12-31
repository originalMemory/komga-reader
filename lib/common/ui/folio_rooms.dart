part of 'landscape.dart';

/// 以书桌为定位基准，近景保留原比例，远景和桌面向两侧延伸。
extension _FolioRooms on _Folio {
  Color _tone(int day, int night) => Color(dark ? night : day);

  void _wash(Rect bounds, List<Color> colors, {List<double>? stops}) {
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
          stops: stops,
        ).createShader(bounds),
    );
  }

  void _attic(double w, double x, double floor) {
    final sky = _tone(0xff9dcac5, 0xff253751);
    final sun = Offset(x - 63, 78);
    _wash(
      Rect.fromLTRB(0, -238, w, 266),
      [sky.withAlpha(0), sky.withAlpha(69), _tone(0xffffdb9a, 0xff73617c), _tone(0xfff49b6c, 0xffbc7364)],
      stops: const [0, .49, .76, 1],
    );
    art._glow(canvas, sun, 131, _Folio.cream.withValues(alpha: dark ? .29 : .94));
    _oval(sun.dx, sun.dy, 26, 26, const Color(0xfffff8df));
    final rng = math.Random(144);
    for (int i = 0; i < w / 34; i++) {
      final u = rng.nextDouble() * w, y = 24 + rng.nextDouble() * 119;
      if (dark) {
        art._star(canvas, Offset(u, y), rng.nextDouble() * 3 + 1, _Folio.cream);
      } else {
        _oval(u, y, 55, 3.5, _Folio.cream.withValues(alpha: .51));
        _oval(u + 6, y - 3, 22, 6, _Folio.cream.withValues(alpha: .47));
      }
    }
    for (int i = 0; i < 4; i++) {
      final p = Offset(x - 33 + i * 18, 110 - 20 * math.sin(i * .9));
      _stroke(
        Path()
          ..moveTo(p.dx - 6, p.dy - 3)
          ..relativeQuadraticBezierTo(5, 0, 6, 3)
          ..relativeQuadraticBezierTo(2, -5, 8, -6),
        shadow,
        1.45,
      );
    }
    for (int j = 0; j < 3; j++) {
      final color = [_tone(0xffbd8265, 0xff534565), _tone(0xffad5842, 0xff403858), _tone(0xff643b3a, 0xff242942)][j];
      final hill = Path()..moveTo(0, 270);
      for (double u = 0; u < w + 20; u += 18) {
        hill.lineTo(u, 145 + j * 27 + 21 * math.sin(u / 67 + j) + rng.nextDouble() * 12);
      }
      _fill(
        hill
          ..lineTo(w, 270)
          ..close(),
        color.withValues(alpha: .54),
      );
    }
    _at(x + 67, 204, 1, () {
      final roof = _tone(0xff365458, 0xff19283c);
      _box(-17, -83, 34, 101, wood);
      _box(-14, -82, 20, 98, _tone(0xfff2ab68, 0xff996148));
      _fill(
        Path()
          ..moveTo(-23, -83)
          ..lineTo(-10, -106)
          ..lineTo(-4, -135)
          ..lineTo(0, -147)
          ..lineTo(8, -107)
          ..lineTo(22, -83)
          ..close(),
        roof,
      );
      _box(-1, -158, 2, 18, brass);
      _fill(
        Path()
          ..moveTo(0, -158)
          ..relativeLineTo(16, 4)
          ..relativeLineTo(-16, 4),
        _Folio.wax,
      );
      for (final y in [-83.0, -52.0]) {
        _box(-21, y, 42, 4, roof);
      }
      for (final u in [-11.0, -3.0, 5.0]) {
        _box(u, -45, 5, 33, roof, 2);
      }
      _oval(-3, -66, 11, 11, roof);
      _oval(-3, -66, 9, 9, _Folio.cream);
      _stroke(
        Path()
          ..moveTo(-3, -73)
          ..lineTo(-3, -66)
          ..lineTo(2, -64),
        shadow,
        1.4,
      );
    });
    for (int j = 0; j < 2; j++) {
      for (double u = -35; u < w; u += 43) {
        final y = 187 + j * 32 + rng.nextDouble() * 27;
        final roof = j == 0 ? _tone(0xff92423a, 0xff242035) : _tone(0xff3a4946, 0xff151b30);
        _box(u, y, 44, 270 - y, j == 0 ? _tone(0xffdb9162, 0xff53344b) : wood);
        _box(u + 29, y - 26, 5, 22, roof);
        _fill(
          Path()
            ..moveTo(u - 5, y)
            ..relativeLineTo(15, -21)
            ..relativeLineTo(28, 0)
            ..relativeLineTo(10, 21),
          roof,
        );
        _stroke(
          Path()
            ..moveTo(u - 5, y)
            ..relativeLineTo(15, -21)
            ..relativeLineTo(28, 0),
          _Folio.gold,
          .9,
        );
        for (int i = 0; i < 6; i++) {
          _box(u + 5 + i % 3 * 12, y + 6 + i ~/ 3 * 15, 5, 9, rng.nextBool() ? _Folio.gold : roof, 2);
        }
      }
    }
    _box(0, 248, w, 19, shadow);
    _box(0, 249, w, 2, _Folio.gold);
    _wash(Rect.fromLTRB(0, 258, w, floor), [_tone(0xffd89052, 0xff844427), _tone(0xff9a522b, 0xff532c29), shadow]);
    for (int i = 0; i < 70; i++) {
      _box(
        rng.nextDouble() * w,
        260 + rng.nextDouble() * (floor - 260),
        16 + rng.nextDouble() * 109,
        1,
        (i.isOdd ? _Folio.cream : shadow).withValues(alpha: .16),
      );
    }
    for (int i = 0; i < 44; i++) {
      _oval(x - 137 + rng.nextDouble() * 247, 84 + rng.nextDouble() * 166, 1, .95, _Folio.cream.withValues(alpha: .68));
    }
  }

  void _writingDesk(double x) {
    // 书口托住折页纸城，内页沿中线略微抬起。
    _at(x - 41, 231, 1, () {
      for (final side in [-1.0, 1.0]) {
        canvas.save();
        canvas.scale(side, 1);
        final leaf = Path()
          ..moveTo(0, 0)
          ..quadraticBezierTo(52, -25, 145, -14)
          ..lineTo(157, 26)
          ..quadraticBezierTo(51, 14, 0, 33)
          ..close();
        for (int j = 5; j >= 0; j--) {
          final page = leaf.shift(Offset(0, j * 3));
          _fill(page, j == 5 ? _Folio.wax : _Folio.cream);
          _stroke(page, brass);
        }
        canvas.restore();
      }
    });
    for (int i = 0; i < 3; i++) {
      _book(x - 48 + i % 2 * 6, 280 - i * 18, 140 - i % 2 * 10, 17, [_Folio.green, _Folio.wax, _Folio.green][i]);
    }

    _at(x - 82, 318, .57, () => _inkwell(0, 0, 1));
    _at(x + 133, 280, 1, () {
      _oval(0, 3, 38, 8, shadow.withValues(alpha: .5));
      _oval(0, 0, 36, 6, _Folio.cream);
      _stroke(
        Path()
          ..moveTo(19, -25)
          ..cubicTo(43, -34, 37, -8, 18, -8),
        _Folio.cream,
        5,
      );
      _fill(
        Path()
          ..moveTo(-24, -28)
          ..lineTo(24, -28)
          ..quadraticBezierTo(19, 6, 0, 1)
          ..quadraticBezierTo(-21, 5, -24, -28),
        _Folio.cream,
      );
      _oval(0, -27, 24, 6, _Folio.gold);
      _oval(0, -27, 21, 4, shadow);
      _stroke(
        Path()
          ..moveTo(-4, -24)
          ..lineTo(-4, -14)
          ..lineTo(1, -11),
        brass,
      );
      _box(-3, -14, 9, 10, _Folio.wax, 1);
      for (final u in [-5.0, 6.0]) {
        _stroke(
          Path()
            ..moveTo(u, -34)
            ..relativeCubicTo(13, -18, -14, -18, 0, -33),
          _Folio.cream.withValues(alpha: .55),
          1.7,
        );
      }
    });
  }

  // 折页中的街屋共用底线，展开时交替受光。
  void _town(double open) {
    for (int i = -3; i <= 3; i++) {
      final x = i * 36.0 * open;
      _at(x, 0, 1, () {
        canvas.scale(.12 + .88 * open, .55 + .45 * open);
        final h = i == 0 ? 109.0 : 45.0 + 15 * (i.abs() % 3);
        _box(-18, -h, 36, h, i.isEven ? _Folio.cream : const Color(0xffe5b575));
        _box(6, -h, 12, h, shadow.withAlpha(58));
        _fill(
          Path()
            ..moveTo(-22, -h)
            ..lineTo(0, -h - (i == 0 ? 38 : 17))
            ..lineTo(22, -h)
            ..close(),
          i == 0 ? _Folio.green : _Folio.wax,
        );
        for (int j = 0; j < 6; j++) {
          _box(-12 + j % 3 * 9, -39 + j ~/ 3 * 17, 5, 10, dark ? _Folio.gold : wood, 2);
        }
        _box(-19, -3, 38, 3, brass);
        if (i == 0) {
          _oval(0, -84, 13, 13, wood);
          _oval(0, -84, 11, 11, _Folio.cream);
          _stroke(
            Path()
              ..moveTo(-6, -89)
              ..lineTo(0, -84)
              ..lineTo(0, -92),
            shadow,
            1.6,
          );
        }
      });
    }
  }

  void _rotunda(double w, double x, double floor) {
    _wall(w, floor, _tone(0xffba8452, 0xff543834), _Folio.wax);
    for (int i = -9; i <= 9; i++) {
      _at(x, 272, 1, () {
        final width = 27 + 5 * math.sin(i * 3.6);
        _spine(-width / 2, -65, width, 150 + 19 * math.cos(i * 5), i + 10, .8 + .14 * math.sin(i * 2.4));
        art._star(canvas, const Offset(0, -190), 6, _Folio.gold);
      }, angle: i * .113 + .016 * math.sin(i * 2));
    }
    art._glow(canvas, Offset(x, 178), 139, _Folio.gold.withAlpha(125));
  }

  void _readingDesk(double x) {
    _at(x - 132, 302, 1, () {
      for (int j = 0; j < 2; j++) {
        final u = j * 21.0 - 12, y = -21.0 - [43, 69][j];
        _box(u - 6, y, 12, -y - 7, _Folio.cream, 3);
        _box(u + 3, y + 2, 3, -y - 10, _Folio.gold);
        art._glow(canvas, Offset(u, y - 7), 31, _Folio.gold.withValues(alpha: .82));
        _fill(
          Path()
            ..moveTo(u, y - 19)
            ..quadraticBezierTo(u - 10, y, u, y)
            ..quadraticBezierTo(u + 9, y, u, y - 19),
          const Color(0xfffff3c6),
        );
        _oval(u, -8, 10, 4, brass);
      }
      _book(-49, -6, 92, 13, _Folio.green);
    });
  }
}
