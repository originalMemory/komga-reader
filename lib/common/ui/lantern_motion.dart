part of 'landscape.dart';

// 两组分镜与停留画面共用图集坐标。只在转场中提交曲面网格。
const _seatedFox = Rect.fromLTRB(57, 0, 479, 627);
const _lyingFox = Rect.fromLTRB(635, 69, 1254, 627);
const _inkFox = Rect.fromLTRB(10, 633, 563, 1247);
const _runningFox = Rect.fromLTRB(605, 735, 1253, 1089);
const _handscroll = Rect.fromLTRB(8, 744, 619, 1144);
const _brassLamp = Rect.fromLTRB(786, 630, 1103, 1243);

// 顶点间平滑分配骨骼权重，避免关节处出现硬折线。
double _weight(double a, double b, double x) {
  final f = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return f * f * (3 - 2 * f);
}

Offset _pivot(Offset p, Offset joint, double angle) {
  final v = p - joint;
  final cos = math.cos(angle), sin = math.sin(angle);
  return joint + Offset(cos * v.dx - sin * v.dy, sin * v.dx + cos * v.dy);
}

void _lanternMesh(
  Canvas c,
  ui.Image image,
  Rect src,
  int columns,
  int rows,
  Offset Function(double u, double v) vertex, {
  Color Function(double, double)? color,
  ColorFilter? filter,
  double opacity = 1,
}) {
  final count = (columns + 1) * (rows + 1);
  final colors = color == null ? null : Int32List(count);
  final pos = Float32List(2 * count), uv = Float32List(2 * count);
  final indices = Uint16List(6 * rows * columns);
  int n = 0, k = 0;
  for (int j = 0; j <= rows; j++) {
    final v = j / rows;
    for (int i = 0; i <= columns; i++) {
      final u = i / columns;
      if (i < columns && j < rows) {
        final below = n + columns + 1;
        indices[k++] = n;
        indices[k++] = below;
        indices[k++] = n + 1;
        indices[k++] = below;
        indices[k++] = below + 1;
        indices[k++] = n + 1;
      }
      final point = vertex(u, v);
      pos[n * 2] = point.dx;
      pos[n * 2 + 1] = point.dy;
      uv[n * 2] = src.left + src.width * u;
      uv[n * 2 + 1] = src.top + src.height * v;
      if (color != null) colors![n] = color(u, v).toARGB32();
      n++;
    }
  }
  final mesh = ui.Vertices.raw(VertexMode.triangles, pos, textureCoordinates: uv, colors: colors, indices: indices);
  final shader = ui.ImageShader(
    image,
    TileMode.clamp,
    TileMode.clamp,
    Matrix4.identity().storage,
    filterQuality: FilterQuality.medium,
  );
  c.drawVertices(
    mesh,
    BlendMode.modulate,
    Paint()
      ..shader = shader
      ..colorFilter = filter
      ..color = Colors.white.withValues(alpha: opacity),
  );
  mesh.dispose();
  shader.dispose();
}

extension _FoxScroll on _LanternScene {
  ColorFilter? get _warm => art.dark ? const ColorFilter.mode(Color(0xffffe6c6), BlendMode.modulate) : null;

  // 伏卧时下巴和爪子接触书脊。抬头、伸爪、尾尖回摆依次发生，眼鼻一起绕颈部转动。
  Offset _reach(Canvas c, Offset bed, double width) {
    final press = _beat(t, .055, .19);
    final release = _beat(t, .216, .28);
    final lift = _beat(t, 0, .2);
    final flick = math.sin(_beat(t, .04, .23) * math.pi);
    final height = width / _lyingFox.size.aspectRatio;
    final neck = Offset(width * .36, height * .32);
    final elbow = Offset(width * .137, height * .335);
    final hip = Offset(width * .8, height * .31);
    final origin = bed - Offset(width / 2, height / 2);
    // 爪尖随肘部转过，落爪时才带动卷轴。尾根先摆，尾尖滞后。
    Offset pose(double u, double v) {
      var pt = Offset(width * u, height * v);
      if (u < .56) {
        final head = (1 - _weight(.31, .56, u)) * (1 - _weight(.395, .62, v));
        final ear = 1 - _weight(0, .24, v);
        final paw = (1 - _weight(.08, .19, u)) * _weight(.34, .51, v);
        pt = _pivot(pt, neck, .16 * lift * head) - Offset(2 * lift + 6 * flick * ear, 3 * lift) * head;
        if (paw > 0) {
          pt =
              _pivot(pt, elbow, paw * (.245 * press - .40 * release)) +
              Offset(-4 * (press - release), 12 * press - 26 * release - 3 * flick) * paw;
        }
      }
      if (u > .43 && v > .32) {
        final tail = _weight(.43, .67, u) * _weight(.32, .91, v);
        final sweep = _weight(.14, .39, t - .065 * tail);
        pt = _pivot(pt, hip, tail * (.36 * sweep - .18 * math.sin(sweep * math.pi * 1.42)));
      }
      return origin + pt;
    }

    if (t < .52) _lanternMesh(c, fox, _lyingFox, 28, 24, pose, filter: _warm, opacity: 1 - _beat(t, .365, .52));
    return pose(.61, .985);
  }

  // 白狐的墨尾先落在纸上，墨线沿着背部展开。起身时爪子按住纸面，铃铛稍晚停稳。
  void _rise(Canvas c, Offset center, double width, double progress) {
    final reveal = _beat(progress, .4, .70);
    if (reveal <= 0) return;
    final up = _beat(progress, .52, .85);
    final nod = math.sin(_beat(progress, .645, .96) * math.pi * 2) * (1 - _beat(progress, .74, .96));
    final chime = math.sin((progress - .69) * math.pi * 7) * _beat(progress, .67, .75) * (1 - _beat(progress, .76, 1));
    final inkColor = Color.lerp(const Color(0xff3f3022), Colors.white, _weight(.48, 1, reveal))!;
    final h = width / _inkFox.size.aspectRatio;
    final start = center - Offset(width / 2, h / 2);
    // 墨尾先着纸，再沿脊背点染。头部整体显影，不用直线裁切五官。
    _lanternMesh(
      c,
      fox,
      _inkFox,
      22,
      18,
      (u, v) {
        final head = _weight(.34, .58, u) * (1 - _weight(.32, .69, v));
        final bell = math.max(0.0, 1 - ((u - .83).abs() + (v - .49).abs()) * 6);
        final tail = (1 - _weight(.04, .49, u)) * _weight(.39, .8, v);
        final angle = head * (.32 * (1 - up) - .085 * nod);
        final point = Offset(width * u, h * v);
        final neck = Offset(width * .7, h * .46);
        return start +
            _pivot(point, neck, angle) +
            Offset(
              -head * 8 * (1 - up) + bell * chime * 4,
              head * (9 * (1 - up) - 3 * nod) + tail * 8 * math.sin(9 * u + progress * 13) * (1 - up),
            );
      },
      filter: _warm,
      color: (u, v) {
        final delay = .62 * _weight(.02, .61, u);
        final a = _weight(delay, delay + .38, reveal);
        return inkColor.withValues(alpha: a);
      },
    );
  }

  void _writeScroll(_LanternArt ink, Offset bed, Offset center, Offset painted, bool wide) {
    final c = ink.c;
    final push = _beat(t, .145, .3);
    final travel = _beat(t, .24, .71);
    final open = _beat(t, .19, .7);
    final curl = math.sin(open * math.pi);
    // 先翘起纸边迎住爪尖，再由前爪压下推出。
    final tap = 3 * math.sin(math.pi * _beat(t, .15, .245)) - 7 * _beat(t, .04, .145) * (1 - travel);
    final source = Offset(bed.dx - 80, -43);
    final at = Offset.lerp(source, center, travel)! + Offset(-18 * push * (1 - travel), -46 * curl + tap);
    final width = ui.lerpDouble(132, wide ? 386 : 280, open)!;
    final angle = -.07 - .20 * travel - .12 * curl;
    // 卷轴从爪下滚过，升起的纸面遮住卧姿后再显出画中狐。
    // 收爪后纸面才越过前爪，尾尖坐标同时作为落墨起点。
    final above = t < .285;
    final tip = above || t >= .66 ? null : _reach(c, bed, wide ? 231 : 190);
    c.save();
    c.translate(at.dx, at.dy);
    c.rotate(angle);
    _paper(ink, width, 0, curl, 0);
    if (t > .5) {
      final trail = _beat(t, .50, .85);
      for (int i = 0; i < 4; i++) {
        final f = _beat(trail, i * .18, i * .18 + .28);
        if (f > 0) ink.paw(Offset(17 + i * 22.0, 52 - (i % 2) * 9), .81 * (f + .26 * math.sin(math.pi * f)), .82);
      }
    }
    final stamp = t < .98 ? math.sin(_beat(t, .81, .98) * math.pi) : 0.0;
    if (stamp > 0) {
      final seal = Offset(width * .341, .182 * width);
      art._glow(c, seal, 21 * stamp, const Color(0xffec5718).withValues(alpha: .46 * stamp));
      c.drawRect(
        Rect.fromCenter(center: seal, width: width * .053 + 8 * stamp, height: width * .053 + 8 * stamp),
        ink.line(const Color(0xffaa3218), stamp, 1.3),
      );
    }
    c.restore();
    if (above) _reach(c, bed, wide ? 231 : 190);
    final stroke = _beat(t, .285, .66);
    if (tip != null && stroke > 0 && stroke < 1) {
      final start = tip;
      final end = painted + (at - center) * .74 + Offset(wide ? -66 : -51, wide ? 58 : 44);
      final path = Path()
        ..moveTo(start.dx, start.dy)
        ..cubicTo(start.dx + 24, start.dy - 64, end.dx - 50, end.dy + 37, end.dx, end.dy);
      final arc = path.computeMetrics().first;
      final head = _beat(stroke, 0, .68), tail = _beat(stroke, .31, 1);
      // 中锋与两道飞白沿同一条轨迹收笔。
      final pressure = math.sin(math.pi * stroke);
      final brush = arc.extractPath(arc.length * tail, arc.length * head);
      for (int i = 0; i < 3; i++) {
        c.drawPath(
          brush.shift(Offset(0, i * 3.3 * pressure)),
          ink.line(const Color(0xff392c20), .87 - i * .19, (6 - i * 2.4) * pressure),
        );
      }
      final drop = arc.getTangentForOffset(head * arc.length)!.position;
      for (int i = 1; i <= 7; i++) {
        final d = Offset.fromDirection(i * 2.4, i * 2.8 * stroke);
        c.drawCircle(drop + d, (i % 3 + .8) * pressure, ink.fill(ink.green, .76));
      }
    }
    _rise(c, painted + (at - center) * .74, wide ? 178 : 136, t);
  }

  // 画心用同一组纹理坐标。纸卷展开时波峰向右传递，合灯时按圆柱投影压缩两侧。
  void _paper(_LanternArt ink, double width, double bend, double curl, double brass, {double opening = 1}) {
    final c = ink.c;
    final roll = width * 67 / _handscroll.width;
    final half = ui.lerpDouble((width / 2 - roll) * opening, 49, bend)!;
    final height = ui.lerpDouble(width / _handscroll.size.aspectRatio, 162, bend)!;
    final depth = bend * 1.44;
    double x(double u) => depth == 0 ? (2 * u - 1) * half : half * math.sin((2 * u - 1) * depth) / math.sin(depth);
    double y(double u, double v) =>
        height * (v - .5) +
        bend * (18 + 72 * (1 - bend)) * u * (1 - u) * (2 * v - 1) -
        curl * math.sin(math.pi * u) * (26 + 14 * math.sin(6 * u - 9 * t));
    c.save();
    c.translate(0, height / 2 - 14);
    c.scale(1, .16);
    art._glow(c, Offset.zero, width * .57, Colors.black.withValues(alpha: .45 * (1 - bend)));
    c.restore();
    final src = Rect.fromCenter(
      center: _handscroll.center,
      width: (_handscroll.width - 134) * opening,
      height: _handscroll.height,
    );
    _lanternMesh(c, props, src, 36, 1, (u, v) => Offset(x(u), y(u, v)), opacity: 1 - brass);
    final edgePath = Path()..moveTo(x(0), y(0, .14));
    for (int i = 0; i <= 36; i++) {
      final u = i / 36;
      edgePath.lineTo(x(u), y(u, .14));
    }
    for (int i = 36; i >= 0; i--) {
      final u = i / 36;
      edgePath.lineTo(x(u), y(u, .86));
    }
    final shine = math.max(bend, curl) * (1 - brass);
    if (shine > 0) {
      c.drawPath(
        edgePath..close(),
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(-half, 0),
            Offset(half, 0),
            [
              Color.fromRGBO(83, 42, 14, .48 * shine),
              Color.fromRGBO(255, 221, 135, .73 * shine),
              Color.fromRGBO(255, 246, 194, .97 * shine),
              Color.fromRGBO(99, 51, 18, .55 * shine),
            ],
            [0, .31, .63, 1],
          ),
      );
    }
    if (bend > 0) {
      // 纸边先围成椭圆铜箍，再由上下盖扣住。灯纸边缘的明暗随旋转移动。
      for (final side in [-1, 1]) {
        final rim = Rect.fromCenter(center: Offset(0, side * height * .356), width: half * 2, height: 22 * bend);
        final a = shine * .96;
        c.drawOval(rim, ink.line(const Color(0xff78431b), a, 3));
        c.drawOval(rim.translate(0, -1), ink.line(const Color(0xffffd987), a, 1));
      }
      for (int i = 0; i < 5; i++) {
        final angle = math.pi * ((i / 5 + bend * .55) % 1 - .5);
        final x = half * math.sin(angle);
        c.drawLine(Offset(x, -height * .35), Offset(x, height * .35), ink.line(const Color(0xff82501b), .44 * shine, 1.7));
      }
    }
    for (final sign in [-1, 1]) {
      final w = ui.lerpDouble(roll, 5, bend)!;
      final src = Rect.fromLTWH(sign < 0 ? _handscroll.left : _handscroll.right - 67, _handscroll.top, 67, _handscroll.height);
      final rect = Rect.fromCenter(center: Offset(sign * (half + w / 2), 0), width: w, height: height);
      c.drawImageRect(
        props,
        src,
        rect,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..color = Colors.white.withValues(alpha: 1 - brass),
      );
    }
  }

  void _wrapLamp(_LanternArt ink, Offset center, Offset painted, Offset lamp, bool wide) {
    final c = ink.c;
    final bend = _beat(t, .17, .76);
    final gather = _beat(t, .18, .78);
    final lid = _beat(t, .39, .79);
    final brass = _beat(t, .62, .81);
    final fire = _beat(t, .34, .81);
    final settle = math.sin(_beat(t, .69, 1) * 2 * math.pi) * (1 - _beat(t, .77, 1));
    final tassel = math.sin((t - .5) * math.pi * 6.5) * (1 - _beat(t, .61, 1));
    final at = Offset.lerp(center, lamp, gather)! - Offset(0, 43 * math.sin(math.pi * gather) + 4 * settle);
    c.save();
    c.translate(at.dx, at.dy);
    c.rotate(-.27 * (1 - bend) + .028 * settle);
    art._glow(c, Offset.zero, 172, ink.gold.withValues(alpha: (art.dark ? .43 : .29) * fire));
    final width = wide ? 386.0 : 280.0;
    if (brass < 1) _paper(ink, width, bend, 0, brass * brass);
    for (int i = 0; i < 4; i++) {
      final f = 1 - _beat(t, .01 + i * .04, .14 + i * .04);
      if (f > 0) ink.paw(Offset(17 + i * 22.0, 52 - (i % 2) * 9), .81 * f, .82);
    }
    final k = 128 / _brassLamp.width;
    final bounds = Rect.fromCenter(center: Offset.zero, width: 128, height: k * _brassLamp.height);
    void metal(Rect crop, Offset shift, double alpha) {
      if (alpha <= 0) return;
      final target = (bounds.topLeft + (crop.topLeft - _brassLamp.topLeft) * k + shift) & (crop.size * k);
      c.drawImageRect(
        props,
        crop,
        target,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..color = Colors.white.withValues(alpha: alpha),
      );
    }

    if (lid == 1 && settle == 0) {
      metal(_brassLamp, Offset.zero, 1);
    } else if (lid > 0) {
      // 上盖与灯脚分别扣入，红穗绕挂点跟随回摆。
      metal(const Rect.fromLTRB(786, 630, 1103, 769), Offset(0, -39 * (1 - lid) + 4 * settle), lid);
      metal(const Rect.fromLTRB(786, 1062, 1103, 1243), Offset(0, 46 * (1 - lid)), lid);
      metal(const Rect.fromLTRB(786, 769, 1060, 1062), Offset.zero, brass);
      c.save();
      c.translate(47, -67);
      c.rotate(.27 * tassel);
      c.translate(-47, 67);
      metal(const Rect.fromLTRB(1060, 769, 1103, 1062), Offset.zero, lid);
      c.restore();
    }
    c.restore();
    // 画里的狐狸随纸向右转到背面，剪影从左边绕回。保持头、肩连在一起。
    final turn = _beat(t, .18, .59);
    if (turn < 1) {
      final foxWidth = wide ? 178.0 : 136.0;
      final h = foxWidth / _inkFox.size.aspectRatio;
      final dip = math.sin(turn * math.pi);
      final half = ui.lerpDouble(width * .39, 49, bend)!;
      c.save();
      c.translate(at.dx, at.dy);
      c.rotate(-.27 * (1 - bend));
      c.clipRect(Rect.fromLTRB(-half, -160, half, 160));
      _lanternMesh(
        c,
        fox,
        _inkFox,
        24,
        18,
        (u, v) {
          final point = _pivot(
            Offset((u - .5) * foxWidth, (v - .5) * h),
            Offset(foxWidth * .2, 0),
            dip * .2 * (1 - _weight(.3, .7, v)),
          );
          final flat = painted - center + point;
          final local = _pivot(flat, Offset.zero, .27);
          // 在卷轴后遮住转走的部分，保留鼻尖和耳朵的轮廓。
          final flatX = local.dx / (width * .39);
          final theta = flatX + turn * 1.64;
          final projected = theta + bend * .58 * (math.sin(theta) - theta);
          return Offset(half * projected, local.dy * (1 - .39 * bend) + dip * 8);
        },
        filter: _warm,
        color: (u, v) {
          final f = _weight(.04 + .075 * u, .205 + .075 * u, t);
          return Color.lerp(Colors.white, const Color(0xff463321), f)!;
        },
      );
      c.restore();
    }

    c.save();
    c.translate(at.dx, at.dy);
    c.clipRect(const Rect.fromLTWH(-49.5, -57.5, 93, 115));
    final spin = _beat(t, .325, .955);
    final flash = math.sin(fire * math.pi);
    art._glow(c, Offset.zero, 64, const Color(0xffffe294).withValues(alpha: flash * .75));
    ink.pavilion(Offset(4 + 62 * (1 - spin), -10), .88 * fire);
    if (spin > 0) {
      final run = math.sin(spin * math.pi);
      final phase = (t - .34) * math.pi * 7;
      final stride = .5 + .5 * math.cos(phase);
      final tuck = run * stride;
      c.translate(-5 - 88 * (1 - spin), 27);
      _stride(c, run, phase, stride, tuck, fire, const ColorFilter.mode(Color(0xff351a0b), BlendMode.srcIn));
    }
    c.restore();
  }

  void _stride(Canvas c, double run, double phase, double stride, double tuck, double opacity, ColorFilter? filter) {
    _lanternMesh(
      c,
      fox,
      _runningFox,
      26,
      14,
      (u, v) {
        // 前后足绕肩、髋收拢再蹬出，背脊随步幅起伏，尾尖稍后跟上。
        final tail = (1 - _weight(.08, .45, u)) * (1 - _weight(.38, .66, v));
        final fore = _weight(.55, .75, u) * _weight(.435, .65, v);
        final hind = (1 - _weight(.32, .55, u)) * _weight(.52, .84, v);
        var point = Offset(87 * (u - .5), 87 / _runningFox.size.aspectRatio * (v - .5));
        if (fore > 0) point = _pivot(point, const Offset(18, 2), fore * tuck * .86);
        if (hind > 0) point = _pivot(point, const Offset(-4, 1), -hind * tuck * .82);
        return point + Offset(0, run * (tail * 7 * math.sin(phase + u * 4) - 5 * (1 - stride)) - tuck * 5 * (fore + hind));
      },
      filter: filter,
      opacity: opacity,
    );
  }

  // 换姿时只显示一张原画。蹬地锁定后爪，落地先定前爪，身体和尾巴随后回落。
  void _boundAcross(Canvas c, Offset seat, Offset point, Offset bed, bool intoBooks, bool wide, double time) {
    const crouch = Rect.fromLTRB(0, 180, 620, 570);
    const spring = Rect.fromLTRB(625, 82, 1254, 572);
    const catchPaws = Rect.fromLTRB(0, 636, 611, 1204);
    const turn = Rect.fromLTRB(674, 735, 1254, 1164);
    final landing = intoBooks ? bed - const Offset(0, 21) : seat + const Offset(0, 48);
    if (intoBooks && t < .145) {
      _sit(c, seat, t * 1.41, 1);
      return;
    }
    if (!intoBooks && t < .205) return;
    if (t >= .84) {
      if (intoBooks) {
        _onBooks(c, bed, wide ? 231 : 190, 1 - t, 1);
      } else {
        _sit(c, seat, 1 - t, 1);
      }
      return;
    }
    // 以爪垫为局部原点控制身体俯仰，尾根与尾梢错开相位。
    void pose(Rect frame, Offset at, Offset anchor, double width, double angle, double swing, {bool flip = false}) {
      c.save();
      c.translate(at.dx, at.dy);
      if (flip) c.scale(-1, 1);
      c.rotate(angle);
      final height = width / frame.size.aspectRatio;
      final curled = frame == turn;
      _lanternMesh(c, bound, frame, 22, 16, (u, v) {
        final tail = curled
            ? _weight(.56, .91, u) * _weight(.2, .65, v)
            : frame == catchPaws
            ? (1 - _weight(.06, .41, u)) * (1 - _weight(.19, .48, v))
            : 1 - _weight(.06, .24, u);
        final lag = tail * math.sin(t * 16 - tail * 1.6);
        var pt = Offset((u - anchor.dx) * width, (v - anchor.dy) * height);
        // 俯冲时颈部反向转动，鼻尖保持向前，落爪后再低头。
        if (frame == catchPaws) {
          final head = _weight(.55, .72, u) * (1 - _weight(.64, .8, v));
          pt = _pivot(pt, Offset(-width * .19, -height * .37), head * (.14 - angle * .68));
        }
        if (curled) {
          final head = (1 - _weight(.26, .5, u)) * (1 - _weight(.55, .8, v));
          final look = _beat(t, .726, .84);
          pt = _pivot(pt, Offset(width * .14, -height * .31), head * (intoBooks ? .15 : -.24) * look);
          pt += Offset(0, head * look * (intoBooks ? 6 : -13));
        }
        return pt + Offset(lag * swing * .36, lag * swing);
      }, filter: _warm);
      c.restore();
    }

    if (intoBooks && t < .235) {
      final press = _beat(t, .145, .23);
      pose(crouch, seat + const Offset(18, 52), const Offset(.72, .768), 148, -.16 * (1 - press), 7);
    } else if (intoBooks && t < .345) {
      final lift = _beat(t, .235, .345);
      final toe = seat + const Offset(-10, 52);
      final end = point + const Offset(-38, 60);
      pose(spring, Offset.lerp(toe, end, lift * lift)!, const Offset(.25, .92), 149, .18 - .20 * lift, 12);
    } else if (t < .58) {
      final emerge = intoBooks ? 1.0 : _beat(t, .23, .48);
      final tint = Color.lerp(const Color(0xff371e0d), art.dark ? const Color(0xffffe6c6) : Colors.white, emerge)!;
      final scale = (88 + emerge * (69 + 26 * math.sin(time * math.pi))) / 87;
      final stride = math.sin(math.pi * time);
      c.save();
      c.translate(point.dx, point.dy);
      c.scale(intoBooks ? scale : -scale, scale);
      c.rotate((time - .5) * 1.05);
      _stride(
        c,
        1,
        time * math.pi * 2,
        stride,
        .55 * (1 - stride),
        intoBooks ? 1 : _beat(t, .205, .278),
        ColorFilter.mode(tint, BlendMode.modulate),
      );
      c.restore();
    } else if (t < .706) {
      final touch = _beat(t, .58, .70);
      final toe = landing + Offset(intoBooks ? 5 : 1, 0);
      final reach = point + Offset(intoBooks ? 66 : -66, 54);
      pose(
        catchPaws,
        Offset.lerp(reach, toe, touch)!,
        const Offset(.88, .967),
        147,
        -.4 * (1 - touch) + .055 * touch,
        9,
        flip: !intoBooks,
      );
    } else {
      final fold = _beat(t, .706, .84);
      final at = landing + Offset(intoBooks ? -22 - 40 * fold : 24 + 8 * fold, 5 * math.sin(fold * math.pi));
      pose(turn, at, const Offset(.155, .80), intoBooks ? (wide ? 198 : 167) : 129, -.10 * (1 - fold), 10, flip: !intoBooks);
    }
  }

  // 头部以颈铃为支点，身体在起跳前下沉，脚掌和尾根留在苔石上。
  void _sit(Canvas c, Offset seat, double pose, double opacity, {bool ink = false}) {
    if (opacity <= 0) return;
    final crouch = _beat(pose, .015, .21);
    final twitch = math.sin(_beat(pose, 0, .16) * math.pi);
    final sweep = _beat(pose, .07, .26);
    final width = 119.0, h = width / _seatedFox.size.aspectRatio;
    _lanternMesh(
      c,
      fox,
      _seatedFox,
      20,
      24,
      (u, v) {
        final head = _weight(.23, .62, u) * (1 - _weight(.31, .49, v));
        final tail = _weight(.66, .88, v) * _weight(.12, .84, u);
        final ear = 1 - _weight(.02, .18, v);
        final p = _pivot(Offset((u - .5) * width, (v - .5) * h), Offset(28, -24), head * (.19 * crouch - .12 * twitch));
        return seat +
            p +
            Offset(
              9 * crouch * (1 - v) - ear * twitch * 6 - tail * 11 * sweep,
              crouch * 16 * (1 - _weight(.29, .7, v)) - tail * 13 * sweep,
            );
      },
      filter: _warm,
      opacity: opacity,
      color: ink
          ? (u, v) => Color.lerp(Colors.white, const Color(0xff3f3024), _weight(.02, .22, pose + .11 * (v - .8)))!
          : null,
    );
  }

  // 书堆承重后回弹，狐尾最后垂下来。反向离开书案时先抬头。
  void _onBooks(Canvas c, Offset bed, double width, double phase, double opacity) {
    if (opacity <= 0) return;
    final h = width / _lyingFox.size.aspectRatio;
    final lift = _beat(phase, .02, .23);
    _lanternMesh(
      c,
      fox,
      _lyingFox,
      22,
      18,
      (u, v) {
        final head = (1 - _weight(.31, .55, u)) * (1 - _weight(.4, .58, v));
        final tail = _weight(.4, .68, u) * _weight(.34, .93, v);
        final swing = math.sin(phase * math.pi * 5) * _weight(0, .09, phase);
        final p = _pivot(Offset((u - .5) * width, (v - .5) * h), Offset(-width * .14, -h * .18), .19 * lift * head);
        return bed + p + Offset(tail * (12 * swing + 18 * lift), -tail * 18 * lift - head * 5 * lift);
      },
      filter: _warm,
      opacity: opacity,
    );
  }

  // 风带过的近枝掠过转身处，散叶比枝条晚一步离开。
  void _brushPast(_LanternArt ink, Offset seat, double time) {
    final u = _beat(time, .085, .35);
    if (u == 0 || u == 1) return;
    final f = math.sin(math.pi * u);
    final p = seat + Offset(-118, 139 - 202 * u);
    ink.branch(p, 1.28, -.84 + .86 * u, alpha: f);
    for (int i = 0; i < 7; i++) {
      final leaf = seat + Offset(-94 + i * 21.0 + 60 * u, 88 - i * 7 - 182 * u + 17 * math.cos(i + u * 4));
      final c = ink.c;
      c.save();
      c.translate(leaf.dx, leaf.dy);
      c.rotate(i * .87 + u * 3);
      c.drawPath(
        Path()
          ..moveTo(-14, 0)
          ..quadraticBezierTo(2, -6, 14, 0)
          ..quadraticBezierTo(2, 3, -14, 0),
        ink.fill(i % 3 == 0 ? ink.gold : ink.green, f * .8),
      );
      c.restore();
    }
  }

  // 前爪落下时掀起书页，纸峰遮住收腿动作，落回书堆后露出伏卧的狐狸。
  void _turnLeaf(_LanternArt ink, Offset bed) {
    final u = _beat(t, .62, .88);
    if (u == 0 || u == 1) return;
    final c = ink.c;
    final hinge = bed + const Offset(-42, -15);
    final lift = math.sin(math.pi * u);
    final rect = Rect.fromCenter(center: hinge - Offset(0, 37 * lift), width: 173, height: 93 * lift);
    final leaf = Path()
      ..moveTo(rect.left, rect.bottom)
      ..quadraticBezierTo(rect.left + 14, rect.center.dy, rect.left + 44 * u, rect.top)
      ..quadraticBezierTo(rect.center.dx, rect.top - 17 * lift, rect.right - 28 * u, rect.top + 12 * lift)
      ..quadraticBezierTo(rect.right - 34 * lift, rect.center.dy, rect.right, rect.bottom)
      ..quadraticBezierTo(rect.center.dx, rect.bottom - 22 * lift, rect.left, rect.bottom);
    c.drawPath(
      leaf,
      Paint()
        ..shader = ui.Gradient.linear(
          rect.centerLeft,
          rect.centerRight,
          [
            for (final shade in [0xffb48045, 0xffffedbe, 0xffdeb06c]) Color(shade).withValues(alpha: lift),
          ],
          [0, .24 + .55 * u, 1],
        ),
    );
    c.drawPath(leaf, ink.line(ink.gold, lift, 1));
    c.save();
    c.clipPath(leaf);
    ink.branch(rect.bottomRight, -.78, .49, alpha: lift * .55);
    c.restore();
  }

  // 竹竿向内收直，节间抽出隔板。竹叶随跃起的风摆到书阁一侧。
  void _shelves(_LanternArt ink, double left, double arc, double p) {
    final c = ink.c;
    final grow = _beat(t, .25, .66);
    for (int i = 0; i < 3; i++) {
      final x = left + 12 + i * 57.0;
      final base = Offset(x, -28);
      final tip = Offset(x + (1 - grow) * (66 - i * 13), -305 + i * 41);
      final rail = Color.lerp(ink.green, const Color(0xff744226), grow)!;
      c.drawLine(base, tip, ink.line(rail, .85 * arc, 8));
      c.drawLine(base + const Offset(3, 0), tip + const Offset(3, 0), ink.line(ink.gold, .8 * arc, 1));
      for (int j = 0; j < 4; j++) {
        final joint = Offset.lerp(base, tip, (j + .6) * .24)!;
        final length = 7 + (i == 2 ? 12 : 52) * _beat(t, .23 + j * .046, .51 + j * .046);
        c.drawLine(joint - const Offset(5, 0), joint + Offset(length, 0), ink.line(rail, .95 * arc, 5));
        c.drawLine(joint - const Offset(5, 2), joint + Offset(length, -2), ink.line(ink.gold, .85 * arc, 1));
      }
      ink.branch(tip, .84, .56 + .37 * p, alpha: arc * (1 - grow));
    }
  }

  // 悬灯投出的扇形光束扫过竹林，影子先投到雾上，再从灯面跃出。
  void _project(_LanternArt ink, Offset origin, Offset seat, double arc) {
    final c = ink.c;
    final reach = _beat(t, .025, .49);
    final end = Offset.lerp(origin, seat - const Offset(0, 46), reach)!;
    if (reach == 0) return;
    final spread = reach * 126;
    final beam = Path()
      ..moveTo(origin.dx, origin.dy - 24)
      ..lineTo(end.dx, end.dy - spread)
      ..lineTo(end.dx, end.dy + spread)
      ..lineTo(origin.dx, origin.dy + 24)
      ..close();
    c.save();
    c.clipPath(beam);
    c.drawPath(
      beam,
      Paint()
        ..shader = ui.Gradient.linear(
          origin,
          end,
          [
            const Color(0xffffc660).withValues(alpha: .66 * arc),
            const Color(0xffffec99).withValues(alpha: .28 * arc),
            Colors.transparent,
          ],
          [0, .6, 1],
        ),
    );
    ink.branch(Offset.lerp(origin, end, .48)!, -reach * 1.1, .38 * reach, alpha: arc * .62);
    c.restore();
  }

  // 从案上抽出书页，绕书脊扇形打开。扇骨沿灯罩圆周落成竖直的灯棱。
  void _leaves(_LanternArt ink, Offset book, Offset lamp) {
    final c = ink.c;
    for (int i = 0; i < 9; i++) {
      final d = i / 8;
      final f = _beat(t, .1 + .12 * d, .71 + .12 * d);
      if (f == 0 || f == 1) continue;
      final lift = math.sin(math.pi * f);
      final angle = (d - .5) * math.pi;
      final x = math.sin(angle) * 48;
      final p = Offset.lerp(book, lamp + Offset(x, 54), f)! - Offset(35 * lift, 45 * lift);
      final tilt = ui.lerpDouble(-1.49, 0, f)! + lift * (angle * .94 + .54);
      final h = 99 + 12 * lift + 12 * f;
      final w = 8 + 32 * lift + 13 * f * math.cos(angle);
      c.save();
      c.translate(p.dx, p.dy);
      c.rotate(tilt);
      final rect = Rect.fromLTRB(-w / 2, -h, w / 2, 0);
      final sheet = Path()
        ..moveTo(-w / 2, 0)
        ..quadraticBezierTo(-w / 2 + 15 * lift, -h * .5, -w / 2, -h)
        ..lineTo(w / 2, -h)
        ..quadraticBezierTo(w / 2 + 15 * lift, -h * .5, w / 2, 0)
        ..close();
      final alpha = _weight(0, .16, f) * (1 - _weight(.72, 1, f));
      c.drawPath(
        sheet,
        Paint()
          ..shader = ui.Gradient.linear(rect.topLeft, rect.topRight, [
            Color(art.dark ? 0xff986033 : 0xffb48a50).withValues(alpha: alpha),
            const Color(0xffffdfa0).withValues(alpha: alpha),
          ]),
      );
      c.drawPath(sheet, ink.line(ink.gold, alpha, 1));
      c.clipPath(sheet);
      for (int j = 1; j < 5; j++) {
        c.drawLine(
          Offset(-w / 2 + 6, -h + j * 6),
          Offset(w / 2, -h + j * 6),
          ink.line(const Color(0xff5c3321), alpha * .52, 1),
        );
      }
      c.restore();
    }
  }

  // 石阶与阁楼被墨痕收入长卷。卷轴从林间向两边打开，留在原地的爪印沿纸面排开。
  void _landscapeScroll(_LanternArt ink, Offset porch, Offset center, Offset painted, bool wide) {
    final c = ink.c;
    final f = _beat(t, .16, .75);
    final bow = math.sin(f * math.pi);
    final at = Offset.lerp(porch, center, f)! - Offset(0, 27 * bow);
    final width = (wide ? 386.0 : 280.0) * (.81 + .19 * f);
    if (f > 0) {
      c.save();
      c.translate(at.dx, at.dy);
      c.rotate(-.27 * f + .18 * bow);
      c.scale(1, _beat(t, .16, .34));
      _paper(ink, width, 0, bow * .7, 0, opening: f);
      for (int i = 0; i < 4; i++) {
        final step = _beat(t, .59 + i * .067, .76 + i * .067);
        if (step > 0) ink.paw(Offset(17 + i * 22.0, 52 - (i % 2) * 9), .81 * step, .82);
      }
      c.restore();
    }
    _rise(c, painted + at - center, wide ? 178 : 136, t);
  }
}
