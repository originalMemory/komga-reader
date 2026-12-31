part of 'epub_bg_view.dart';

/// 插画设计坐标与纸面相同，单栏沿用宽图的取景位置。
class _PaperPainter extends CustomPainter {
  final _PaperStyle style;
  final ValueNotifier<double> phase;
  final bool? spread;
  final DecorationImage illustration;
  final ui.FragmentShader? shader;
  final ui.Image? image;
  _PaperPainter(this.style, this.phase, this.spread, this.illustration, this.shader, this.image) : super(repaint: phase);
  bool get wide => spread != null;
  bool get dark => style.dark;
  double get w => wide ? 1100 : 390;
  double get h => wide ? 688 : 844;
  // 幽灯每三轮环境动效才有一次萤火引狐。
  double get cycle => style.theme == BookTheme.lantern ? (phase.value * 3) % 1 : phase.value;

  // 以原画眼睛为原点。横版两种裁切共用同一张底稿，竖版的狐狸约大 1.5 倍。
  Offset get _eye {
    if (!wide) return Offset(dark ? 417 : 414, dark ? 990 : 989);
    return Offset((style.manga ? 984 : 966) + (dark ? 2.5 : 0), dark ? 453 : 455);
  }

  Size get _sheet => wide ? Size(style.manga ? 1134 : 1100, 688) : const Size(598, 1294);

  void _foxPose(ui.FragmentShader effect) {
    final seconds = phase.value * 108;
    final s = cycle * 36;
    double pulse(double at, double rise, double fall) {
      final dt = s - at;
      return ease(1 - dt.abs() / (dt < 0 ? rise : fall));
    }

    // 萤火停在鼻尖前，先竖耳，再循光抬头，回落时眨眼。
    final follow = ease((seconds - 3.2) / 1.9) * ease((8.1 - seconds) / 1.8);
    final ear = pulse(2.1, .18, .47) - .26 * pulse(2.63, .14, .36) +
        .74 * pulse(14.6, .24, .58) + .86 * pulse(28.3, .18, .46);
    var blink = 0.0;
    for (final at in const [1.28, 7.47, 12.86, 19.59, 20.03, 26.1, 33.32]) {
      blink += pulse(at, .105, .185);
    }
    final breath = math.sin(tau * s / 4.5 + .36 * math.sin(tau * s / 12));
    final scale = wide ? 1.0 : 1.5;
    final eye = _eye;
    final sheet = _sheet;
    effect
      ..setFloat(16, eye.dx / sheet.width)
      ..setFloat(17, eye.dy / sheet.height)
      ..setFloat(18, scale / sheet.width)
      ..setFloat(19, scale / sheet.height)
      ..setFloat(20, .14 * follow + .012 * breath)
      ..setFloat(21, breath)
      ..setFloat(22, .28 * ear)
      ..setFloat(23, blink);
  }

  static const pi = math.pi, tau = 2 * math.pi;

  double unit(double x) => x.clamp(0.0, 1.0);
  double ease(double x) {
    x = unit(x);
    return x * x * (3 - 2 * x);
  }

  double square(double x) => x * x;
  Color alpha(Color c, double a) => c.withValues(alpha: unit(a * style.opacity));
  Paint fill(Color c, double a) => Paint()..color = alpha(c, a);
  Paint line(Color c, double a, double width) => fill(c, a)
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round;
  void glow(Canvas c, Offset p, double r, Color co, double a) {
    c.drawCircle(p, r, Paint()..shader = ui.Gradient.radial(p, r, [alpha(co, a), alpha(co, 0)]));
  }

  @override
  bool shouldRepaint(_PaperPainter old) =>
      style != old.style ||
      spread != old.spread ||
      phase != old.phase ||
      shader != old.shader ||
      illustration != old.illustration;

  void _light(Canvas canvas, Size size, ui.FragmentShader effect) {
    final src = Size(image!.width.toDouble(), image!.height.toDouble());
    final crop = applyBoxFit(BoxFit.cover, src, size).source;
    final rect = illustration.alignment.resolve(null).inscribe(crop, Offset.zero & src);
    final paper = style.theme.paper(dark);
    final uniforms = [
      size.width,
      size.height,
      rect.left / src.width,
      rect.top / src.height,
      rect.width / src.width,
      rect.height / src.height,
      cycle,
      dark ? 1.0 : 0.0,
      wide ? 1.0 : 0.0,
      style.manga ? 1.0 : 0.0,
      illustration.opacity,
      style.opacity,
      paper.r,
      paper.g,
      paper.b,
      switch (style.theme) {
        BookTheme.tide => 0.0,
        BookTheme.jade => 1.0,
        BookTheme.orrery => 2.0,
        BookTheme.petal => 3.0,
        BookTheme.folio => 4.0,
        BookTheme.seasons => 5.0,
        BookTheme.lantern => 6.0,
        BookTheme.plain => throw StateError('留白没有纸面动效'),
      },
    ];
    for (final (i, value) in uniforms.indexed) {
      effect.setFloat(i, value);
    }
    final paint = Paint()..shader = effect;
    if (style.theme == BookTheme.lantern) {
      _foxPose(effect);
      // 与底图共用裁切。单栏裁掉左侧时，右下的白狐仍然可见。
      final sx = size.width / crop.width;
      double x(double u) => (src.width * u - rect.left) * sx;
      double y(double v) => (src.height * v - rect.top) * sx;
      canvas.drawRect(Rect.fromLTRB(x(wide ? .73 : .50), y(wide ? .59 : .71), size.width, size.height), paint);
      if (x(wide ? .32 : .72) > 0) {
        canvas.drawRect(Rect.fromLTRB(0, 0, x(wide ? .32 : .72), y(.38)), paint);
        canvas.drawRect(Rect.fromLTRB(0, y(.81), x(wide ? .32 : .48), size.height), paint);
      }
    } else if (style.manga) {
      canvas.drawRect(Rect.fromLTWH(0, 0, size.width * .19, size.height), paint);
      canvas.drawRect(Rect.fromLTRB(size.width * .81, 0, size.width, size.height), paint);
    } else {
      canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height * .235), paint);
      canvas.drawRect(Rect.fromLTRB(0, size.height * .685, size.width, size.height), paint);
    }
  }

  @override
  void paint(Canvas c, Size size) {
    if (size.isEmpty) return;
    c.save();
    final clip = wide && !style.manga ? _EpubFramePainter.imageInsets.deflateRect(Offset.zero & size) : Offset.zero & size;
    c.clipRect(clip);
    if (shader case final effect?) {
      _light(c, size, effect);
      // 潮汐的水纹和光束全部由着色器绘制，其余主题保留花瓣、星轨等独立物件。
      if (style.theme == BookTheme.tide) {
        c.restore();
        return;
      }
    }
    final scale = math.max(size.width / w, size.height / h);
    final alignment = style.manga ? const Alignment(1, -.45) : _paperAlignment(style.theme, spread);
    final offset = alignment.alongOffset(Offset(size.width - w * scale, size.height - h * scale));
    c.translate(offset.dx, offset.dy);
    c.scale(scale);
    final t = cycle;
    if (style.manga) {
      margin(c, t);
    } else {
      switch (style.theme) {
        case BookTheme.plain:
          break;
        case BookTheme.jade:
          jade(c, t);
        case BookTheme.petal:
          petal(c, t);
        case BookTheme.orrery:
          orrery(c, t);
        case BookTheme.tide:
          tide(c, t);
        case BookTheme.folio:
          folio(c, t);
        case BookTheme.lantern:
          lantern(c, t);
        case BookTheme.seasons:
          seasons(c, t);
      }
    }
    c.restore();
  }

  // 大屏漫画有独立的横版插画，动效仅随两岸和书边的景物绘制。
  void margin(Canvas c, double t) {
    final f = .5 - .5 * math.cos(t * tau);
    switch (style.theme) {
      case BookTheme.plain:
        break;
      case BookTheme.jade:
        ripple(c, const Offset(85, 483), t, 71, tone(0xff317e7b, 0xff98e5e1));
        glow(c, const Offset(970, 109), 60, Colors.amber, .16 * f);
      case BookTheme.petal:
        for (int j = 0; j < 4; j++) {
          final u = (t + j * .25) % 1;
          bloom(
            c,
            Offset(j.isEven ? 72 + 23 * math.sin(tau * u) : w - 66 + 12 * math.cos(tau * u), 105 + 346 * u),
            5 * u + j,
            .84,
            .84 * math.sin(pi * u),
            purple: j.isOdd,
          );
        }
      case BookTheme.orrery:
        glow(c, Offset(w - 91, 89), 49, Colors.amber, .24 * f);
        for (int j = 0; j < 10; j++) {
          final p = Offset(j.isEven ? 55.0 + j * 6 : w - 80 + 32 * math.sin(j), 80 + j * 51.0);
          glow(c, p, 8, tone(0xff9b632a, 0xffffdfad), .72 * square(math.sin(t * pi + j)));
        }
      case BookTheme.tide:
        for (final p in [const Offset(64, 373), const Offset(1026, 460)]) {
          glow(c, p, 90, tone(0xff37b7c4, 0xffb9f6ff), .24 * f);
        }
      case BookTheme.folio:
        for (final x in [56.0, w - 56]) {
          haze(c, x, h * (.29 + .42 * f), 36, 140, Colors.amber, .22 * f);
        }
      case BookTheme.lantern:
        lantern(c, t);
      case BookTheme.seasons:
        ripple(c, Offset(w - 79, 627), t, 68, tone(0xff317e7b, 0xff98e5e1));
        leaf(
          c,
          Offset(w - 66 + 17 * math.sin(t * tau), 147 + 295 * t),
          7 * t,
          1.12,
          tone(0xffbe531a, 0xfff7b568),
          .87 * math.sin(t * pi),
        );
    }
  }

  void lantern(Canvas c, double t) {
    final z = t * tau;
    final moon = wide ? Offset(style.manga ? 990 : 1005, 70) : const Offset(322, 50);
    final pearl = tone(0xffffda89, 0xffd3fbe4);
    glow(c, moon, 59 + 9 * math.sin(z), pearl, .09 + .12 * square(math.cos(z)));
    for (var i = 0; i < 3; i++) {
      final u = (t + i * .34) % 1;
      final x = moon.dx + 170 * (u - .5);
      haze(c, x, moon.dy + i * 8 - 6, 47, 6.0 + i * 2, tone(0xffaa9470, 0xff14302a),
          .28 * square(math.sin(pi * u)), angle: -.18);
    }
    final gold = tone(0xffa96510, 0xffffd474);
    final seconds = phase.value * 108;
    if (seconds < 8.6 && shader != null) {
      final approach = ease((seconds - .6) / 2.7);
      final rise = ease((seconds - 3.3) / 2.4);
      final away = ease((seconds - 5.7) / 2.9);
      final eye = _eye;
      final scale = wide ? 1.0 : 1.5;
      final x = -94 + 56 * approach - 39 * away + 3 * math.sin(seconds * 3);
      final y = 24 - 28 * approach - 19 * rise - 43 * away + 2 * math.sin(seconds * 4);
      final point = Offset((eye.dx + x * scale) * w / _sheet.width, (eye.dy + y * scale) * h / _sheet.height);
      final intensity = ease((seconds - .6) / 1.2) * (1 - away);
      glow(c, point, 12, Colors.amber, (dark ? .48 : .27) * intensity);
      c.drawCircle(point, 1.55, fill(tone(0xffbe7717, 0xfffffac9), intensity));
    }
    for (var i = 0; i < (wide ? 11 : 7); i++) {
      final a = z * (3 + i % 3) + i * 2.4;
      final x = (wide ? 45 : 17) + i * 3 + 13 * math.cos(a) + 5 * math.sin(2 * a);
      final y = style.manga ? 82 + i * 49.0 : 68 + (i * 37 % (wide ? 100 : 70));
      final point = Offset(i.isEven ? x : w - x, (i % 3 == 0 ? y : h - y) + 19 * math.sin(a + i));
      final strength = square(.5 + .5 * math.sin(z * (6 + i % 5) + i * 4));
      glow(c, point, 10, gold, strength * (dark ? .55 : .27));
      c.drawCircle(point, 1.45, fill(dark ? const Color(0xfffff2c1) : gold, strength * .87));
    }
    // 从白狐背后的枫枝落下，避开脸和页脚。
    final u = t * 6;
    if (u < 1) {
      c.save();
      c.translate(w - (wide ? 43 : 20) - 11 * math.sin(u * tau * 2) - 14 * u, h - (wide ? 194 : 164) + 103 * u);
      c.rotate(.4 + u * 3 + .6 * math.sin(tau * u));
      c.scale(.68, .54 + .24 * math.cos(u * tau * 3));
      _maple(c, tone(0xffb83e17, 0xffff9351), .82 * ease(u * 6) * ease((1 - u) * 5));
      c.restore();
    }
  }

  Color tone(int a, int b) => Color(dark ? b : a);
  void haze(Canvas c, double x, double y, double rx, double ry, Color col, double a, {double angle = 0}) {
    c.save();
    c.translate(x, y);
    c.rotate(angle);
    c.scale(1, ry / rx);
    glow(c, Offset.zero, rx, col, a);
    c.restore();
  }

  void ripple(Canvas c, Offset p, double u, double r, Color co, {double alpha = .44}) {
    for (int j = 0; j < 3; j++) {
      final v = unit((u - .13 * j) / .71);
      if (v <= 0 || v >= 1) continue;
      final a = alpha * math.sin(pi * v) * (1 - .19 * j);
      final d = r * math.sqrt(v);
      final rect = Rect.fromCenter(center: p, width: d * 2, height: d * .32);
      for (int i = 0; i < 2; i++) {
        final start = i * pi - .41 + j * .26;
        c.drawArc(rect, start, 2.78, false, line(co, a, .94));
        c.drawArc(rect.shift(Offset(0, -1.3)), start + .3, 1.64, false, line(Colors.white, a * .87, .95));
      }
    }
  }

  // 山水：薄雾、瀑布和水中倒影。
  void jade(Canvas c, double t) {
    final phase = t * tau;
    final ink = tone(0xff397d79, 0xff74cbd4), foam = tone(0xffffffff, 0xffd5f8ff), gold = tone(0xffd38247, 0xffffe7a4);
    final sx = wide ? 813.0 : 38.0, sy = wide ? 162.0 : 48.0;
    final v = .5 + .5 * math.sin(phase);
    glow(c, Offset(sx, sy), wide ? 72 : 48, gold, (dark ? .15 : .21) * (.28 + v * .72));
    for (int i = 0; i < 6; i++) {
      final x = (t + i * .17) % 1;
      final y = wide ? 47 + i * 4.0 : 32 + i * 7.0;
      haze(
        c,
        w * (1.35 * x - .18),
        y + 4 * math.cos(phase + i),
        w * .205,
        21 + i * 2.0,
        i.isEven ? ink : foam,
        (dark ? .077 : .17) * square(math.sin(x * pi)),
        angle: -.091,
      );
    }
    final x = wide ? w - 84 : 37.0;
    final y = wide ? h - 166 : h - 67;
    final tall = wide ? 172.0 : 68.0;
    final tilt = wide ? -36.0 : 18.0;
    for (int j = 0; j < 19; j++) {
      final u = (t * 4 + j * .618) % 1, a = square(math.sin(u * pi));
      final dx = 14 * math.sin(j * 5);
      Offset at(double q) => Offset(x + dx + tilt * (1 - square(1 - q)) - tilt, y - tall * (1 - q));
      final p = at(u);
      final path = Path()..moveTo(p.dx, p.dy);
      for (int i = 1; i < 9; i++) {
        final q = at(u - i * .031);
        path.lineTo(q.dx, q.dy);
      }
      c.drawPath(path, line(foam, .075 * a, 6.8));
      c.drawPath(path, line(j % 4 == 0 ? ink : foam, a * (j % 4 == 0 ? .08 : .19), j % 3 + .49));
    }
    haze(c, x, y, 65 + 15 * v, 14 + 7 * v, foam, dark ? .16 : .63);
    for (int i = 0; i < 4; i++) {
      final f = (t + .26 * i) % 1;
      for (int j = 0; j < 6; j++) {
        haze(
          c,
          w * (.18 + .64 * f) + 42 * (j - 3),
          y + 7 - 8 * i + 7 * math.cos(i + phase + j * 1.34),
          w * .123,
          17 + i * 2.0,
          i == 1 ? ink : foam,
          (dark ? .048 : .098) * math.sin(f * pi),
          angle: .055 * math.sin(phase + j),
        );
      }
    }
    ripple(c, Offset(x + (wide ? -48 : 43), y + 6), t * 2 % 1, wide ? 74 : 44, ink);
    ripple(c, Offset(w * (wide ? .28 : .60), h - (wide ? 90 : 54)), (t + .41) % 1, wide ? 88 : 51, ink, alpha: .33);
    for (int i = 0; i < 24; i++) {
      final a = square(.5 + .5 * math.sin(i * 3.33 + phase * 2));
      final x = w * (wide ? .72 : .44) + math.sin(9.1 * i) * 46 + 8 * math.sin(i + phase);
      final y = h - (wide ? 132 : 88) + i * 1.33;
      haze(c, x, y, 4 + 16 * a, 1.45, i % 3 == 0 ? gold : foam, a * (dark ? .48 : .73));
    }
  }

  void bloom(Canvas c, Offset p, double a, double k, double f, {bool purple = false}) {
    if (k < .01 || f < .01) return;
    final co = purple ? tone(0xff795493, 0xffe3aeff) : tone(0xffc14266, 0xffff91ac);
    c.save();
    c.translate(p.dx, p.dy);
    c.rotate(a);
    c.scale(k, k * (.34 + .66 * math.cos(a * 1.44).abs()));
    final pet = Path()
      ..moveTo(-8, 0)
      ..cubicTo(-3, -5, 7, -8, 8, -2)
      ..quadraticBezierTo(8, 0, 5.4, .4)
      ..quadraticBezierTo(10, 4, 4, 5)
      ..quadraticBezierTo(-2, 6, -8, 0);
    c.drawPath(
      pet,
      Paint()
        ..shader = ui.Gradient.linear(Offset(-8, 0), Offset(8, 0), [
          alpha(co, f * .93),
          alpha(Color.lerp(co, Colors.white, .73)!, f * .7),
        ]),
    );
    c.drawPath(pet, line(co, .44 * f, .64));
    c.drawLine(Offset(-7, 0), Offset(2, -1), line(Colors.white, .55 * f, .67));
    c.restore();
  }

  // 花笺：花瓣贴纸边飘落，桥下的落花随水纹移动。
  void petal(Canvas c, double t) {
    final phase = t * tau;
    final rose = tone(0xffde7b8b, 0xfff699ba), honey = tone(0xffdc8d2e, 0xffffcd83);
    for (int i = 0; i < 5; i++) {
      final f = .5 + .5 * math.sin(phase + i);
      haze(c, 23 + i * 23.0, (wide ? 48 : 25) + 23 * math.sin(i * 4.2), 58, 40, rose, .18 * f);
    }
    for (int i = 0; i < 6; i++) {
      final u = (t + i * .375) % 1;
      final right = i.isOdd;
      final edge = wide ? 42.0 : 9.0;
      final x = edge + (1 - ease(u * 2.8)) * (14 + 19 * i) + 8 * math.sin(u * tau * 1.6 + i * 4) + 5 * u;
      final y = (wide ? 35 : 15) + (i % 3) * 12 + u * (177 + 23 * i);
      bloom(c, Offset(right ? w - x : x, y), i + u * 5.5, .55 + .13 * (i % 4), .8 * math.sin(pi * u), purple: wide && right);
    }
    final pool = Offset(wide ? 258 : 102, h - (wide ? 109 : 83));
    ripple(c, pool, (t + .12) % 1, wide ? 82 : 50, rose, alpha: .32);
    for (int i = 0; i < 4; i++) {
      final u = (t + .23 * i) % 1;
      final x = pool.dx + (wide ? 194 : 90) * (.47 - u) + 10 * math.sin(u * tau);
      final y = pool.dy + 6 + 14 * math.sin(i * 2.4) + 4 * math.cos(phase + i);
      final a = math.sin(u * pi);
      haze(c, x, y + 3, 13, 2, rose, .22 * a);
      bloom(c, Offset(x, y), .32 * math.sin(phase + i) + .21, .65 + i * .06, a * .83);
    }
    for (int i = 0; i < 4; i++) {
      final x = w - (wide ? 87 : 55) - 21 * i;
      final y = h - 95 + 11 * i + 5 * math.sin(i * 4);
      glow(c, Offset(x, y), 19, honey, .27 * square(.5 + .5 * math.sin(phase + i * 1.3)));
    }
  }

  void leaf(Canvas c, Offset p, double angle, double size, Color co, double a) {
    c.save();
    c.translate(p.dx, p.dy);
    c.rotate(angle);
    c.scale(size);
    final path = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(3, -7, 17, -1)
      ..quadraticBezierTo(7, 6, 0, 0);
    c.drawPath(path, fill(co, a));
    c.drawLine(Offset.zero, Offset(12, -.6), line(Colors.white, a * .6, .58));
    c.restore();
  }

  // 铅印：手机窗光、桌面台灯和杯口热气。
  void folio(Canvas c, double t) {
    final z = t * tau, strength = .5 + .5 * math.cos(z);
    final amber = tone(0xffd58935, 0xffffb341), lit = tone(0xfffffcde, 0xffffdf84), sepia = tone(0xff9a632a, 0xffd39d62);
    final xp = wide ? 57.0 : 94.0, yp = wide ? 26.0 : 0.0;
    if (!wide) {
      c.save();
      c.translate(58, 60);
      for (int i = 0; i < 3; i++) {
        c.save();
        c.translate(i * 23.0 - 22, 0);
        c.rotate(-.62 - .12 * strength);
        c.scale(1, 3.65);
        glow(c, Offset(0, 6), 30, lit, .23 + strength * .26);
        c.restore();
      }
      c.restore();
      glow(c, Offset(65, 74), 65, amber, .08 + .16 * strength);
    } else {
      final lamp = Offset(137, 484);
      glow(c, lamp, 107, amber, .15 + .35 * strength);
      glow(c, lamp, 23 + 9 * strength, lit, .44 + .46 * strength);
      haze(c, 149, 547, 124, 59, lit, .12 + .25 * strength);
      for (int j = 0; j < 6; j++) {
        haze(c, 137 + j * 2.0, 488.0 + 12 * j, 56 + j * 7.0, 26 + j * 3.0, lit, .035 + .083 * strength);
      }
      for (int j = 0; j < 3; j++) {
        final u = (t + j / 3) % 1;
        final path = Path();
        for (int i = 0; i <= 44; i++) {
          final f = i / 44, y = 602 - 90 * u - 42 * f;
          final x = 1017 + 7 * j + f * 10 + 9 * math.sin(z + j + .099 * y) + 9 * math.sin(5 * f + z);
          if (i == 0) {
            path.moveTo(x, y);
          } else {
            path.lineTo(x, y);
          }
        }
        c.drawPath(path, line(lit, .08 * math.sin(u * pi), 5));
        c.drawPath(path, line(lit, (dark ? .31 : .51) * math.sin(u * pi), 1.6));
      }
    }
    c.save();
    c.translate(xp, yp);
    c.rotate(.08 * math.sin(z));
    c.scale(wide ? -1 : 1, 1);
    final a = tone(0xff827134, 0xffcc985a);
    c.drawPath(
      Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(10, 36, 87, 58),
      line(a, .31, 1),
    );
    for (int i = 1; i < 9; i++) {
      final f = i / 9;
      final p = Offset(20 * f + 67 * f * f, 72 * f - 14 * f * f);
      leaf(
        c,
        p,
        (i.isEven ? -.85 : 1.57) + .27 * math.sin(z + i * .72),
        .7 + .3 * math.cos(4 * i),
        a,
        .2 + .11 * square(math.cos(i + z)),
      );
    }
    c.restore();
    for (int j = 0; j < 3; j++) {
      final u = (t + j * .069) % 1;
      final x = wide ? w * .72 - 230 * u : 14 + 131 * u;
      final y = h - (wide ? 172 : 102) - 27 * math.sin(pi * u) + 12 * j;
      final flap = 3 * math.sin(z * 5 + j);
      c.save();
      c.translate(x, y);
      c.scale(1 - .15 * j);
      c.drawPath(
        Path()
          ..moveTo(-7, -2 - flap)
          ..quadraticBezierTo(-3, -3, 0, 0)
          ..quadraticBezierTo(2, -4, 7, -2 - flap)
          ..quadraticBezierTo(3, -1, 0, 2)
          ..close(),
        fill(sepia, .65 * square(math.sin(pi * u))),
      );
      c.restore();
    }
  }

  // 四时：梅枝飘雪、竹叶摇动，落叶和水波共用池面。
  void seasons(Canvas c, double t) {
    final z = t * tau;
    final pink = tone(0xffd94861, 0xfff9a8a0), red = tone(0xffc45c13, 0xffffa256), blue = tone(0xff689aab, 0xffcdf6ff);
    final r = math.Random(84);
    for (int i = 0; i < 12; i++) {
      final f = (t + r.nextDouble()) % 1;
      final dx = wide ? 40 + 15 * r.nextDouble() : 6 + 13 * r.nextDouble();
      final p = Offset(dx + 4 * math.sin(z + i), h - 262 + f * 196);
      c.drawCircle(p, 1 + 1.7 * r.nextDouble(), fill(dark ? Colors.white : blue, .6 * math.sin(f * pi)));
      glow(c, p, 5, Colors.white, .36 * math.sin(f * pi));
    }
    for (int i = 0; i < 3; i++) {
      final f = (t + i * .37) % 1;
      final x = (wide ? 58 : 19) + f * (wide ? 191 : 139) + 12 * math.cos(z + 2 * i);
      final y = (wide ? 32 : 10) + f * (wide ? 34 : 76) + 6 * math.sin(z * 2 + i);
      bloom(c, Offset(x, y), i + f * 7, .67 + i * .09, .76 * math.sin(pi * f));
    }
    final leafColor = tone(0xff678344, 0xff9abc6a);
    for (int i = 0; i < 5; i++) {
      final f = i / 5.0;
      final p = Offset(w - (wide ? 50 : 8) - 101 * f, (wide ? 37 : 15) + 23 * (1 - f) + 5 * math.sin(z + i));
      leaf(c, p, 1.96 + .31 * math.sin(z + i * .5), 1.13 + .51 * math.cos(i), leafColor, .28);
    }
    final pondY = h - (wide ? 74 : 65);
    final p = Offset(w * (wide ? .655 : .454) + 15 * math.sin(z), pondY + 3 * math.cos(z * 2));
    haze(c, p.dx, p.dy, wide ? 112 : 72, 18, red, .12 + .09 * math.sin(z));
    ripple(c, Offset(w * (wide ? .762 : .68), pondY - 8), t, wide ? 100 : 58, blue, alpha: .53);
    ripple(c, Offset(w * (wide ? .246 : .27), pondY + 8), (t + .43) % 1, wide ? 79 : 43, blue, alpha: .39);
    c.save();
    c.translate(p.dx, p.dy);
    c.rotate(-.23 + .19 * math.sin(z));
    _maple(c, red, 1);
    c.restore();
    glow(c, Offset(w * (wide ? .882 : .854), h - (wide ? 127 : 126)), 50, pink, .07 + .11 * square(math.cos(z)));
    if (wide) {
      final u = (t + .03) % 1;
      final x = w - 48 + 9 * math.cos(z), y = 148 + 214 * u;
      leaf(c, Offset(x, y), 2.7 * z, .89, red, .84 * math.sin(u * pi));
    }
  }

  void _maple(Canvas c, Color red, double opacity) {
    final maple = Path()
      ..moveTo(0, 3)
      ..lineTo(-11, 1)
      ..lineTo(-6, -1)
      ..lineTo(-10, -6)
      ..lineTo(-3, -4)
      ..lineTo(0, -10)
      ..lineTo(3, -4)
      ..lineTo(9, -6)
      ..lineTo(7, -1)
      ..lineTo(11, 0)
      ..close();
    final colors = [alpha(red, .41 * opacity), alpha(red, .9 * opacity)];
    c.drawPath(maple, Paint()..shader = ui.Gradient.linear(Offset(0, -8), Offset(0, 2), colors));
    c.drawLine(Offset(0, -5), Offset(1, 6), line(red, .82 * opacity, .8));
  }

  // 星仪：行星沿原画中的椭圆轨道运行。
  void orrery(Canvas c, double t) {
    final gold = Color(dark ? 0xffffd687 : 0xffb47626);
    final blue = Color(dark ? 0xffbfcaff : 0xff7763a3);
    final light = Color(dark ? 0xfffff7d3 : 0xffffe099);
    final phase = t * tau;

    final r = math.Random(672);
    void star(Offset p, double k, double a, Color color) {
      glow(c, p, 4 * k, color, .24 * a);
      glow(c, p, 1.65 * k, light, .47 * a);
      c.save();
      c.translate(p.dx, p.dy);
      c.rotate(.19);
      final path = Path()..moveTo(0, -k);
      for (final o in [Offset(k * .65, 0), Offset(0, k), Offset(-k * .65, 0), Offset(0, -k)]) {
        path.quadraticBezierTo(0, 0, o.dx, o.dy);
      }
      c.drawPath(path, fill(color, a));
      c.drawCircle(Offset.zero, k * .17, fill(light, a));
      c.restore();
    }

    for (int i = 0; i < (wide ? 81 : 48); i++) {
      final x = r.nextDouble() * w;
      final y = i % 2 == 0
          ? 18 + r.nextDouble() * (wide ? 53 : 75)
          : h - (wide ? 79 : 54) - r.nextDouble() * (wide ? 93 : 68);
      final v = square(.5 + .5 * math.sin(phase * (1 + i % 2) + i * 3.87));
      final p = Offset(x, y);
      final col = i % 4 == 1 ? blue : gold;
      if (i % 5 == 0) {
        star(p, 2 + v * 4, .86 * v, col);
      } else {
        c.drawCircle(p, .37 + v * .87, fill(col, (.18 + .66 * v)));
      }
    }
    final sun = wide ? Offset(w * .849, h * .732) : Offset(w * .871, h * .063);
    glow(c, sun, 50, light, .11 + .22 * square(math.cos(phase)));
    star(sun, 6 + 3 * math.sin(phase), .75, gold);
    final origin = wide ? Offset(w * .849, h * .795) : Offset(w * .121, h * .904);
    c.save();
    c.translate(origin.dx, origin.dy);
    c.rotate(wide ? -.04 : -.32);
    for (int i = 0; i < 2; i++) {
      final a = (wide ? 99 : 55) + i * 32.0, b = a * .204, angle = phase * (i + 1) + i * pi + .55;
      final rect = Rect.fromLTRB(-a, -b, a, b);
      c.drawOval(rect, line(gold, .35, .72));
      for (int j = 0; j < 22; j++) {
        c.drawArc(rect, angle - .034 * (j + 1), .036, false, line(gold, .69 * (1 - j / 22), 1.15));
      }
      final p = Offset(a * math.cos(angle), b * math.sin(angle));
      star(p, 5.4, 1, gold);
      c.drawCircle(p, 2.5, fill(light, 1));
    }
    c.restore();

    final f = (t + .06) % 1;
    final x = w * (.11 + .78 * f);
    final p = Offset(x, (wide ? 79 : 78) - (wide ? 39 : 52) * math.sin(f * pi));
    star(p, 6, .9 * square(math.sin(f * pi)), light);
    for (int i = 0; i < 24; i++) {
      final q = f - .004 * i;
      final v = Offset(w * (.11 + .78 * q), (wide ? 79 : 78) - (wide ? 39 : 52) * math.sin(q * pi));
      c.drawCircle(v, 1.3 * (1 - i / 26), fill(gold, .69 * square(math.sin(f * pi))));
    }
  }

  // 潮汐：海底光影、水面折射和波纹。
  void tide(Canvas c, double t) {
    final wave = t * tau, top = wide ? 26.0 : 0.0;
    const blue = Color(0xff288eac), green = Color(0xff48c4be), white = Color(0xffffffff);
    final swell = .5 - .5 * math.cos(wave);
    final y0 = wide ? h - 97 : h - 76;
    if (wide) {
      final tone = dark ? const Color(0xff73dcea) : const Color(0xff279ab6);
      final bell = Offset(1008, 475);
      glow(c, bell, 60, tone, (dark ? .055 : .04) + .145 * swell);
      c.save();
      c.translate(933 + 28 * math.sin(wave), 547 - 11 * math.sin(wave) + 4 * math.cos(wave));
      c.rotate(-.395 + .05 * math.cos(wave));
      c.scale(1, .305);
      glow(c, Offset.zero, 148, tone, (dark ? .08 : .085) + .083 * swell);
      glow(c, Offset(12, -9), 79, white, (dark ? .027 : .16) * swell);
      c.restore();
      // 双栏只在鲸和水母附近保留反光，留出中缝和页码。
      for (final right in [true, false]) {
        final f = wave + (right ? 0 : 2.24);
        final cx = right ? 853 + 76 * math.sin(f) : 203 + 47 * math.sin(f);
        final cy = right ? 568 - 19 * math.sin(f) : 564 - 7 * math.sin(f);
        final light = dark ? const Color(0xffb2f3ff) : white;
        c.save();
        c.translate(cx, cy);
        c.rotate(right ? -.26 : -.11);
        final len = right ? 164.0 : 120.0;
        c.save();
        c.scale(1, .30);
        glow(c, Offset.zero, len, tone, (right ? .115 : .085) * (.82 + .18 * math.cos(f)));
        glow(c, Offset(4, -24), len * .65, light, (dark ? .05 : .25) * (.67 + .33 * math.cos(f)));
        c.restore();
        for (int j = 0; j < (right ? 3 : 2); j++) {
          final g = f + j * 1.65;
          final end = len * (.62 + .18 * math.cos(g)), mid = 22 * math.sin(g);
          final path = Path();
          for (int i = 0; i <= 72; i++) {
            final u = i / 72;
            final x = mid + (u * 2 - 1) * end;
            final y =
                8 * j -
                7 +
                4.3 * math.sin(x * .049 + g) +
                1.7 * math.sin(x * .104 - f + j) +
                2.2 * math.cos(x * .031 + g) +
                4 * math.sin(g);
            if (i == 0) {
              path.moveTo(x, y);
            } else {
              path.lineTo(x, y);
            }
          }
          void tint(double dy, double width, Color col, double a) {
            final ca = a * (.62 + .38 * math.cos(g)) * (right ? 1 : .77);
            c.drawPath(
              path.shift(Offset(0, dy)),
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = width
                ..shader = ui.Gradient.linear(
                  Offset(mid - end, 0),
                  Offset(mid + end, 0),
                  [alpha(col, 0), alpha(col, ca), alpha(col, 0)],
                  [0, .5, 1],
                ),
            );
          }

          tint(1.8, 3.6, tone, .11);
          tint(0, 4, light, dark ? .065 : .22);
          tint(0, 1.1, light, dark ? .32 : .83);
        }
        c.restore();
      }
    } else if (dark) {
      const pearl = Color(0xffddfeff), wash = Color(0xff52bee3);
      final jelly = Offset(w * .785, h * .781);
      glow(c, jelly, 48, wash, .055 + .13 * swell);
      for (int i = 0; i < 3; i++) {
        final radius = 82.0 + i * 23;
        final x = w * .74 + radius * .38 * (swell - .5) + i * 23;
        final y = h - 85 - i * 11 + 6 * math.sin(swell * pi + i * 2);
        c.save();
        c.translate(x, y);
        c.rotate(-.32 + .065 * swell);
        c.scale(1, .16 + .04 * i);
        glow(c, Offset.zero, radius, wash, .15);
        glow(c, Offset(0, -8), radius * .69, pearl, .09);
        c.restore();
      }
    } else {
      for (int j = 0; j < 4; j++) {
        final f = wave + j * 1.69;
        final x = w * (.64 + .31 * math.sin(wave + .66 * j)), y = y0 - j * 14 + 11 * math.sin(f);
        c.save();
        c.translate(x, y);
        c.rotate(-.24 + .09 * math.sin(f));
        c.scale(1, .235);
        glow(c, Offset.zero, 122, j.isEven ? green : blue, .24);
        glow(c, Offset(28, -45), 87, white, .57);
        c.restore();
      }
    }
    if (dark) {
      final a = wide ? .79 : 1.0;
      const ink = Color(0xff8deeff), pearl = Color(0xffddfeff);

      for (int i = 0; i < (wide ? 18 : 9); i++) {
        final x = (i + .32) * w / (wide ? 18 : 9) + 19 * math.cos(wave + i * .85);
        c.save();
        c.translate(x, top);
        c.transform(
          (Matrix4.identity()
                ..setEntry(0, 1, -.38 + .15 * math.sin(i + wave))
                ..scaleByDouble(1.0, 4.8, 1, 1))
              .storage,
        );
        final radius = 26 + 6 * math.cos(i + wave);
        final intensity = .145 * a * (.71 + .29 * math.sin(i + wave));
        c.drawCircle(
          Offset.zero,
          radius,
          Paint()
            ..shader = ui.Gradient.radial(
              Offset.zero,
              radius,
              [alpha(ink, intensity), alpha(ink, intensity * .31), alpha(ink, 0)],
              [0, .38, 1],
            ),
        );
        c.restore();
      }
      for (int j = 0; j < 5; j++) {
        final path = Path();
        for (double x = 0; x <= w + 4; x += 4) {
          final y = top + 4 + j * 6 + 5 * math.sin(.029 * x + wave + j * 1.29) + 4 * math.sin(.065 * x - wave * 2 + j * .89);
          if (x == 0) {
            path.moveTo(x, y);
          } else {
            path.lineTo(x, y);
          }
        }
        c.drawPath(path, line(ink, .056 * a, 2.3));
        c.drawPath(path, line(pearl, .17 * a, .9));
      }

      return;
    }
    final strength = wide ? .8 : 1.0;
    c.save();
    c.translate(0, top);
    final depth = wide ? 98.0 : 121.0;
    c.drawRect(
      Rect.fromLTWH(0, 0, w, depth),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, depth),
          [alpha(blue, .17 * strength), alpha(green, .072 * strength), alpha(blue, 0)],
          [0, .4, 1],
        ),
    );
    for (int i = 0; i < (wide ? 20 : 9); i++) {
      final a = wave + i * 1.73;
      final x = 50.0 * i + 24 + 26 * math.sin(a) + 22 * math.cos(wave + i * .28);
      c.save();
      c.translate(x, 0);
      c.transform(
        (Matrix4.identity()
              ..setEntry(0, 1, -.52 + .2 * math.cos(wave + i * .4))
              ..scaleByDouble(1.0, 3.8, 1, 1))
            .storage,
      );
      final v = .5 + .5 * math.cos(a);
      glow(c, Offset.zero, 26 + 10 * v, blue, (.14 + .15 * v) * strength);
      glow(c, Offset(17, 0), 24 + 8 * v, white, (.56 + .42 * v) * strength);
      glow(c, Offset(23, 0), 10 + 6 * v, white, .49 * strength);
      c.restore();
    }
    c.restore();

    for (int bottom = 0; bottom < (wide ? 1 : 2); bottom++) {
      final sand = bottom == 1;
      for (int j = 0; j < (sand ? 5 : 7); j++) {
        final f = wave + j * .84;
        final path = Path();
        final x0 = sand ? w * (.03 + .14 * math.cos(f)) : 0.0;
        final x1 = w;
        final mid = sand ? w * (.61 + .29 * math.sin(f)) : w * (.5 + .28 * math.cos(f));
        for (double x = x0; x <= x1; x += 2) {
          final u = x / w;
          final arc = 7 * math.sin(x * .023 + f) + 5 * math.cos(.041 * x - .83 * j - wave) + 2 * math.cos(.085 * x - f);
          final y = sand ? y0 + 14 - 12 * j + arc * 1.33 - 65 * u * u * u + 10 * math.cos(f) : top + 1 + 5 * j + arc * .86;
          if (x == x0) {
            path.moveTo(x, y);
          } else {
            path.lineTo(x, y);
          }
        }
        final l = wide ? 240.0 : 135.0;
        void ribbon(double dy, double width, Color co, double intensity) {
          c.drawPath(
            path.shift(Offset(0, dy)),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = width
              ..shader = ui.Gradient.linear(
                Offset(mid - l, 0),
                Offset(mid + l, 0),
                [alpha(co, 0), alpha(co, intensity), alpha(co, 0)],
                [0, .5, 1],
              ),
          );
        }

        final a = (.6 + .35 * math.cos(f)) * strength;
        ribbon(2, 4.1, blue, a * (sand ? .075 : .12));
        ribbon(0, 3.5, white, a * .30);
        ribbon(0, 1.22, white, a * .92);
      }
    }
  }
}
