part of 'landscape.dart';

extension _FolioCuts on _Folio {
  static const _clockRadius = 73.0;

  void _still(double w, double x, Ornament scene) {
    switch (scene) {
      case Ornament.home:
        _story(w, x, 0);
      case Ornament.library:
        _story(w, x, 1);
      case Ornament.footprints:
        _transition(w, x, _Cut.libraryFootprints, 1);
      default:
        _transition(w, x, _Cut.librarySettings, 1);
    }
  }

  void _paperFan(double x, double f) {
    final p = _beat(f, .12, .83);
    _at(x - 41 + 32 * p, 226, 1, () {
      // 同一排纸屋沿书脊依次转成放射状的书背。
      for (int j = -4; j <= 4; j++) {
        _at(j * 29 * (1 - p), 0, 1, () {
          canvas.scale(1 + p * .18 * math.sin(j * 2.1), 1);
          final y = -(56.0 + 76 * p + 19 * math.cos(j * 4));
          final rise = (1 - p) * (j == 0 ? 56 : 21);
          final wall = Path()
            ..moveTo(-14, 0)
            ..lineTo(-14, y)
            ..lineTo(0, y - rise)
            ..lineTo(14, y)
            ..lineTo(14, 0)
            ..close();
          _fill(wall, Color.lerp(j.isEven ? _Folio.cream : brass, [wood, _Folio.green, _Folio.wax][j % 3], p)!);
          _stroke(wall, shadow, 1.4);
          _box(9, y + 2, 5, -y - 3, shadow.withAlpha(83));
          _box(-13, y + 2, 2, -y - 3, _Folio.cream.withAlpha(97));
          _box(-6, -15, 12, 15, wood, 3);
          _box(-10, -4, 21, 2, brass);
          _stroke(
            Path()
              ..moveTo(-14, y)
              ..lineTo(0, y - rise)
              ..lineTo(14, y),
            Color.lerp(_Folio.wax, _Folio.gold, p)!,
            3,
          );
          for (int k = 0; k < 3; k++) {
            _box(-10, y + 9 + k * 14, 20, 1.3, _Folio.gold);
            for (int m = -1; m <= 1; m++) {
              _box(m * 7 - 2, y + 9 + k * 14, 4, 9 * (1 - p), dark ? _Folio.gold : wood);
            }
          }
          if (j == 0) {
            _oval(0, y - rise * .41, 10 * (1 - p), 10 * (1 - p), wood);
            _oval(0, y - rise * .41, 8 * (1 - p), 8 * (1 - p), _Folio.cream);
          }
          if (p > 0) art._star(canvas, Offset(0, y + 29), 6 * p, _Folio.gold);
        }, angle: (j * .28 + .04 * math.cos(j * 3)) * p);
      }
    });
    _at(x - 8, 238, p * .91, _lamp);
    final silk = Path()
      ..moveTo(x - 38, 215)
      ..cubicTo(x - 89 + 92 * p, 248, x - 132 + 144 * p, 273, x - 101 + 128 * p, 332);
    _stroke(silk, _Folio.wax, 7);
    _stroke(silk, _Folio.gold.withAlpha(140), .86);
  }

  void _transition(double w, double x, _Cut cut, double t) {
    if (cut == _Cut.homeLibrary) return _story(w, x, t);
    final p = _beat(t, .17, .83);
    final peak = p == 1 ? 0.0 : math.sin(math.pi * p);
    final desk = cut.a == Ornament.home
        ? 1 - p
        : cut.b == Ornament.home
        ? p
        : 0.0;
    final library = cut.a == Ornament.library ? 1 - p : 0.0;
    final journal = cut.a == Ornament.footprints
        ? 1 - p
        : cut.b == Ornament.footprints
        ? p
        : 0.0;
    final clock = cut.a == Ornament.settings
        ? 1 - p
        : cut.b == Ornament.settings
        ? p
        : 0.0;
    final swing = math.sin(t * math.pi * 3) * math.sin(math.pi * t);
    final spin = math.pi * 2 * clock;
    if (desk + library > 0) {
      final open = desk + library;
      _at(x, 235, 1, () {
        canvas.scale(1, open);
        canvas.translate(-x, -235);
        _paperFan(x, library / open);
      });
    }
    if (clock > 0) {
      _at(x - 82, 143, 1, () => _imprint(156 * clock));
      _at(x - 82, 132, clock, () {
        _box(-63, -13, 126, 26, shadow, 7);
        _box(-58, -10, 116, 20, brass, 6);
        _box(-54, -7, 108, 4, _Folio.gold, 2);
        for (int i = 0; i < 8; i++) {
          _oval(-44 + i * 12, 3, 3, 2, _Folio.wax);
        }
      });
      _at(x + 2, 193, clock, () {
        _box(-6, -92, 12, 133, wood, 3);
        _box(-5, -8, 61, 16, brass, 4);
        _box(47, -7, 10, 54, wood, 3);
      });
      // 节圆半径和齿数同比例，两个相切齿轮反向转动。
      _at(x + 2, 193, .69 * clock, () {
        _gear(45, 18, spin);
        _at(75, 0, 1, () => _gear(30, 12, math.pi / 12 - spin * 1.5));
      });
    }
    if (cut != _Cut.footprintsSettings && journal > 0) _at(x - 100, 305, journal, () => _clock(23, 0));
    if (cut == _Cut.libraryFootprints) {
      _at(x - 8 + 31 * p, 262 + 2 * p - 75 * peak, p + .52 * peak, _card, angle: .14 * p - .37 * swing);
    } else if (journal > 0) {
      _at(x + 23, 264, journal, _card, angle: .14);
    }
    if (journal > 0) _at(x + 70, 292, journal * .83, () => _photo(2), angle: .23 + .33 * swing);
    if (cut != _Cut.homeFootprints && desk > 0) _at(x + 136, 322, .62 * desk, () => _letter(1), angle: .18);
    if (desk + library > 0) {
      _at(x - 52 * desk - 12 * library, 300 + 11 * desk, desk + library, () => _binding(library, 0, 0), angle: -.075 * desk);
    }
    // 保持四个静止姿势一致，头和爪比身体先响应移动的物件。
    final jump = cut == _Cut.homeFootprints || cut == _Cut.settingsHome ? peak : 0.0;
    final paw = journal + (1 - journal) * (_beat(t, .04, .20) - _beat(t, .23, .47));
    final tilt = clock * .24 + swing * (cut == _Cut.footprintsSettings ? .36 : .19);
    _at(
      x + 9 * desk + 110 * library + 116 * journal + 98 * clock,
      242 * desk + 305 * library + 294 * journal + 303 * clock - jump * 91,
      1.03 * desk + .77 * library + .84 * journal + .91 * clock,
      () {
        _cat(
          awake: 1 - desk,
          sit: clock,
          tilt: tilt,
          gaze: -clock + swing,
          paw: paw,
          leap: jump,
          tailLift: .22 * library + .45 * journal + .22 * peak,
          blink: math.pow(peak, 18).toDouble(),
          compress: .55 * math.sin(_beat(t, .69, .95) * math.pi),
        );
      },
      angle: .24 * jump * math.cos(t * math.pi),
    );
    switch (cut) {
      case _Cut.homeLibrary:
        break;
      case _Cut.libraryFootprints:
        for (final side in [-1, 1]) {
          _at(
            x + side * (56 + 62 * peak),
            244 - 122 * peak + side * 48 * swing,
            1.25 * peak,
            () => _photo(side + 1),
            angle: side * peak - .43 * swing,
          );
        }
        _at(x + 30, 263, 1.2 * math.sin(_beat(t, .74, .98) * math.pi), () => _seal(.94));
      case _Cut.homeFootprints:
        _at(x + 136 - 127 * p, 322 - 189 * p, .62 * desk + peak * 1.08, () {
          _letter(1);
          if (peak > 0) {
            _fill(
              Path()
                ..moveTo(-64, -17)
                ..lineTo(0, -62 * peak)
                ..lineTo(64, -17),
              _Folio.gold,
            );
          }
        }, angle: .18 * desk - .49 * peak);
        for (int i = 0; i < 3; i++) {
          final q = _beat(t, .16 + .043 * i, .85 + .03 * i);
          final lift = math.sin(math.pi * q);
          if (lift > 0) {
            _at(
              x + (i - 1) * 105 * q + 71 * (1 - q),
              301 - 215 * q - 70 * lift,
              lift * (i == 1 ? 1.85 : 1.18) * (dark ? .81 : 1),
              () => _photo(i),
              angle: (i - 1) * .44 + swing * .51,
            );
          }
        }
      case _Cut.footprintsSettings:
        final r = 23 + (_clockRadius - 23) * p + 30 * peak;
        _at(x - 100 * (1 - p) + 37 * swing, 305 - 204 * p - 46 * peak, 1, () {
          if (peak > .01) {
            _stroke(
              Path()
                ..moveTo(0, -r)
                ..relativeQuadraticBezierTo(62, -29, 30, -79),
              _Folio.gold.withValues(alpha: peak),
              3,
            );
          }
          _wheel(p, r, spin);
          if (peak > .01) _at(0, 0, peak, () => _gear(68, 24, -spin));
        }, angle: swing * .53);
      case _Cut.settingsHome:
        _at(x - 63 * p, 101 - 23 * p, 1, () {
          art._glow(canvas, Offset.zero, 34 + 82 * peak, _Folio.gold.withValues(alpha: peak * .29));
          if (p < 1) {
            _wheel(1, _clockRadius * (1 - p), spin);
            _oval(0, 0, 25 * p, 25 * p, _Folio.cream);
          }
          if (peak > 0) art._glow(canvas, Offset.zero, 46 * peak, _Folio.cream.withValues(alpha: .61 * peak));
        });
      case _Cut.librarySettings:
        _at(x, 68 + 33 * p, 1, () {
          if (peak > 0) {
            _at(0, 0, peak, () => _gear(75 + 24 * peak, 32, -spin));
            for (int j = 0; j < 16; j++) {
              _at(
                0,
                0,
                peak,
                () => _oval(0, -86, 11, 32, j.isEven ? _Folio.gold : _Folio.green),
                angle: j * math.pi / 8 + spin,
              );
            }
          }
          if (p > 0) _wheel(1, _clockRadius * p, spin);
        });
    }
  }

  void _wheel(double p, double r, double spin) {
    _at(0, 0, r / 73, () {
      if (p < 1) _clock(73 * (1 - p), 0);
      for (int i = 0; i < 8; i++) {
        final a = i * math.pi / 4;
        canvas.drawLine(
          Offset.fromDirection(a, 61 * (1 - p)),
          Offset.fromDirection(a, 70),
          art._pen(wood, .96 * p, 3 + 6 * p),
        );
      }
      canvas.drawCircle(Offset.zero, 68, art._pen(shadow, p, 10));
      canvas.drawCircle(Offset.zero, 72, art._pen(_Folio.gold, p, 2));
      _oval(0, 0, 13 * p, 13 * p, brass);
    }, angle: spin);
  }

  void _card() {
    _box(-27, -39, 54, 78, _Folio.cream, 3);
    _box(-23, -32, 46, 6, _Folio.wax);
    for (int i = 0; i < 7; i++) {
      _box(-22, -21 + i * 8, 44, 1, brass.withValues(alpha: .64));
    }
    _at(9, 15, .65, () => _seal(.84));
  }
}
