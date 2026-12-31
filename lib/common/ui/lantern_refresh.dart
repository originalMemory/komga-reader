part of 'landscape.dart';

// 同一只狐的九幅侧身原画。定位点按原图像素记录，换姿时按着地的爪垫而非画框对齐。
const _chaseFrames = [
  Rect.fromLTRB(68, 19, 394, 325),
  Rect.fromLTRB(547, 46, 935, 325),
  Rect.fromLTRB(1006, 105, 1476, 318),
  Rect.fromLTRB(8, 393, 483, 652),
  Rect.fromLTRB(528, 409, 970, 646),
  Rect.fromLTRB(1040, 354, 1491, 658),
  Rect.fromLTRB(8, 696, 492, 970),
  Rect.fromLTRB(515, 708, 976, 970),
  Rect.fromLTRB(1009, 700, 1486, 980),
];

class _FoxRefresh extends StatelessWidget {
  final _Scenery art;
  final double pull, phase;
  final bool released;
  const _FoxRefresh(this.art, this.pull, this.released, this.phase);

  @override
  Widget build(BuildContext context) {
    // 0..1 跟手且可逆，松手后才进入 1..2。快速刷新也能在收起前落地。
    return SizedBox(
      width: 224,
      height: 80,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: released ? 1 : pull, end: released ? 2 : pull),
        duration: Duration(milliseconds: released ? 460 : 85),
        builder: (_, pose, _) =>
            _LanternSprites(const ['chase'], (images) => _ChaseArt(images['chase']!.image, art, pose, phase)),
      ),
    );
  }
}

class _ChaseArt extends CustomPainter {
  final ui.Image image;
  final _Scenery art;
  final double pose, phase;
  const _ChaseArt(this.image, this.art, this.pose, this.phase);

  @override
  bool shouldRepaint(_ChaseArt old) => old.pose != pose || old.phase != phase || old.image != image || old.art.dark != art.dark;

  @override
  void paint(Canvas c, Size size) {
    final ink = _LanternArt(art, c);
    final pull = math.min(1.0, pose), t = math.max(0.0, pose - 1);
    final flight = ((t - .19) / .54).clamp(0.0, 1.0);
    final lift = 4 * flight * (1 - flight);
    final settle = _weight(.75, 1, t);
    final drift = math.sin(phase * 2 * math.pi);
    final ground = Offset(61 + pull * 17 + flight * 81, 73);
    final shadow = Rect.fromCenter(center: ground, width: 104 - 46 * lift, height: 8);
    // 两岸固定在纸上，只有爪下的阴影随腾空收窄。
    for (final x in [27.0, 99.0, 142.0, 196.0]) {
      final moss = ink.green;
      c.drawOval(Rect.fromCenter(center: Offset(x, 73), width: 31, height: 3), ink.fill(moss, .16));
      ink.branch(Offset(x - 8, 73), .092, -.24, alpha: .78);
    }
    c.drawOval(
      shadow,
      Paint()
        ..shader = ui.Gradient.radial(ground, shadow.width / 2, [
          ink.green.withValues(alpha: .24 - .17 * lift),
          ink.green.withAlpha(0),
        ]),
    );
    final fly = Offset(
      95 + 23 * pull + 81 * _weight(0, .77, t) + 6 * drift,
      10 + 21 * pull - 23 * math.sin(t * math.pi) + 4 * drift,
    );
    for (var i = 1; i <= 4; i++) {
      ink.spark(fly + Offset(-7.0 * i, i * 1.7), .5 * (1 - i / 5) * lift);
    }
    ink.firefly(fly, 1);
    // 收腿到蹬地时先送肩，再伸直后腿。尾根随身体走，尾尖稍迟跟上。
    void draw(int i, Offset paw, Offset at, {double angle = 0, double dip = 0, double plume = 0, double reach = 0}) {
      final r = _chaseFrames[i];
      c.save();
      c.translate(at.dx, at.dy);
      c.rotate(angle);
      _lanternMesh(c, image, r, 22, 16, (u, v) {
        var p = (Offset(r.left + u * r.width, r.top + v * r.height) - paw) * .20;
        if (i == 7) {
          // 前爪伸向落点，后爪绕髋部向腹下收拢，尾巴仍沿原方向上扬。
          final hind = (1 - _weight(.35, .59, u)) * _weight(.43, .66, v);
          p = _pivot(p, const Offset(-41, -25), -.52 * hind * _weight(.61, .76, t));
        }
        final head = _weight(.51, .79, u) * (1 - _weight(.56, .93, v));
        final tail = 1 - _weight(.07, .46, u);
        return p + Offset(reach * _weight(.33, .75, u) * (1 - _weight(.64, .9, v)), head * dip + tail * plume);
      });
      c.restore();
    }

    if (pose < .48) {
      final a = _weight(.18, .58, pull);
      draw(0, const Offset(350, 307), const Offset(76, 72), dip: 6 * a, reach: 4 * a);
    } else if (pose < .72) {
      final a = (pull - .48) / .24;
      draw(1, const Offset(835, 302), Offset(76 + a * 8, 72), dip: 8 * a - 3, plume: -16 * a * a);
    } else if (pose < .89) {
      final a = (pull - .72) / .17;
      draw(2, const Offset(1430, 301), Offset(94 + a * 11, 72), dip: 7 * a - 3, plume: -5 * a);
    } else if (t < .09) {
      final press = _weight(.89, 1, pull);
      draw(3, const Offset(440, 633), const Offset(109, 72), dip: -5 + 5 * press - 7 * t / .09, plume: -3 * press);
    } else if (t < .20) {
      final a = (t - .09) / .11;
      draw(4, const Offset(785, 629), const Offset(69, 72), angle: .18 - .25 * a, plume: 8 * a, reach: 11 * a);
    } else if (t < .36) {
      final a = (t - .20) / .16;
      draw(
        5,
        const Offset(1207, 641),
        Offset(69 + 16 * a * a, 72 - 9 * a * a),
        angle: .19 - .10 * a,
        plume: 6 * a,
        reach: -12 * (1 - a),
      );
    } else if (t < .61) {
      final a = (t - .36) / .25;
      draw(6, const Offset(267, 838), Offset(120 + 26 * a, 52 - 16 * lift), angle: -.13 + .54 * a, plume: -12 * a);
    } else if (t < .76) {
      final a = _weight(.61, .74, t);
      draw(7, const Offset(941, 950), Offset(182 + 5 * a, 56 + 16 * a), angle: -.24 * (1 - a), plume: 5 * a);
    } else {
      draw(
        8,
        const Offset(1445, 962),
        const Offset(187, 72),
        dip: 3 * math.sin(settle * math.pi) - 5 * settle + 1.2 * drift,
        plume: 8 * settle + 3 * drift,
      );
    }
  }
}
