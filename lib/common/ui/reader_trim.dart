part of 'landscape.dart';

/// 菜单留出中部操作区，左右抽屉从靠屏幕的一侧伸入。
CustomPainter? readerDecoration(BuildContext context, Alignment edge) {
  if (BookTheme.of(context) == BookTheme.plain) return null;
  final art = _Scenery(BookTheme.of(context), Theme.brightnessOf(context) == Brightness.dark, _Scene.panel);
  return _ReaderTrim(art, edge);
}

class _ReaderTrim extends CustomPainter {
  final _Scenery art;
  final Alignment edge;
  const _ReaderTrim(this.art, this.edge);

  @override
  bool shouldRepaint(_ReaderTrim old) => edge != old.edge || art.shouldRepaint(old.art);

  @override
  void paint(Canvas canvas, Size size) {
    final side = edge.x != 0, top = edge == Alignment.topCenter;
    final w = size.width, h = size.height;
    if (size.isEmpty) return;
    canvas.save();
    if (edge == Alignment.centerRight) {
      canvas.translate(w, 0);
      canvas.scale(-1, 1);
    }
    // 限制绘制范围，侧栏的目录、设置和关闭按钮始终在装饰上层。
    final depth = side
        ? math.min(190.0, h * .36)
        : top
        ? math.min(23.0, h)
        : math.min(36.0, h * .45);
    final band = Rect.fromLTWH(0, h - depth, w, depth);
    canvas.clipRect(band);
    canvas.saveLayer(
      band,
      Paint()
        ..color = Colors.white.withAlpha(
          side
              ? (edge.x < 0 ? 90 : 70)
              : top
              ? 144
              : 153,
        ),
    );
    final k = side ? math.min(w / 320, depth / 145) : math.min(w / 122, depth / 74);
    final ink = art.ink;
    final dark = art.dark;
    switch (art.style) {
      case BookTheme.plain:
        break;
      case BookTheme.lantern:
        final brush = _LanternArt(art, canvas);
        final reach = math.min(depth * 2, w * .25);
        brush.branch(Offset(0, h - 2), reach / 170, -.22, alpha: .74);
        brush.branch(Offset(w, h - 2), -reach / 170, .22, alpha: .74);
        canvas.drawLine(Offset(reach, h - 3), Offset(w - reach, h - 3), brush.line(brush.gold, .72, .8));
        if (!top) brush.paw(Offset(w / 2, h - 5), .5, -.18);
      case BookTheme.jade:
        final river = _Jade(art, canvas);
        for (int j = 0; j < 3; j++) {
          final path = Path()..moveTo(0, h);
          for (int i = 0; i <= 60; i++) {
            final u = i / 60;
            final y =
                depth *
                (.1 +
                    .05 * j +
                    (.4 - .09 * j) * math.pow(1 - u, 2) * (.9 + .26 * math.sin(27 * u + j * 2) + .08 * math.sin(112 * u)));
            path.lineTo(w * u, h - y);
          }
          path
            ..lineTo(w, h)
            ..close();
          canvas.drawPath(path, river.fill(river.jade, .36));
        }
        river.ripples(Offset(w * .76, h - 6), w * .18, .78);
        if (side) {
          river.pine(Offset(18, h - 9), k * .78, .93);
          river.pine(Offset(52, h - 8), k * .49, .7);
          river.at(Offset(w * .58, h - depth * .47), .24, () => _crane(canvas, dark, _Crane.near));
        } else {
          river.reeds(Offset(9, h + 4), k * .87);
        }
      case BookTheme.orrery:
        final stars = _Orrery(art, canvas);
        final center = Offset(w * .76, h + depth * .86);
        for (final factor in [1.0, 1.12]) {
          canvas.drawOval(
            Rect.fromCenter(center: center, width: w * 1.62, height: depth * 2.25 * factor),
            art._pen(ink, .68, 1),
          );
        }
        for (int j = 0; j < 14; j++) {
          final u = (j + .5) / 14;
          stars.star(Offset(w * u, h - depth * (.13 + .25 * math.sin(u * math.pi * .67))), 1 + (j % 4 == 0 ? 2.8 : 0));
        }
        if (side) {
          art._sphere(canvas, Offset(15, h - 6), 105 * k, .74);
          art._constellation(canvas, Offset(w - 165, h - 53), .8);
        }
        art._moon(canvas, Offset(w * .85, h - depth * (side ? .44 : .27)), k * 14, .96);
      case BookTheme.petal:
        final flowers = _Petal(art, canvas);
        flowers.at(Offset(0, h), () {
          canvas.scale(1, -1);
          flowers.peach(.95);
        }, scale: k * (side ? .65 : .48));
        flowers.at(Offset(w, h), () => flowers.jadeBranch(.85), scale: k * .48);
        for (int j = 1; j < 7; j++) {
          flowers.osmanthus(Offset(w * j / 7, h - 6 - 4 * math.sin(j)), j.isOdd ? 3.4 : 2, .83);
        }
        if (side) flowers.at(Offset(6, h - depth * .8), () => flowers.vine(.8), scale: .53);
      case BookTheme.tide:
        art._waves(canvas, w, h - depth * .19, depth * .32, ink, .42);
        if (side) art._reef(canvas, Offset(16, h + 5), k * 1.72, .9);
        art._shoal(canvas, Offset(w * (side ? .6 : .32), h - depth * .39), k * 1.18, .92);
        art._bubbles(canvas, Offset(w * .74, h - depth * .22), .84);
        if (!top) art._shell(canvas, Offset(w - 25, h - 9), k * .65, .96);
      case BookTheme.folio:
        final desk = _Folio(art, canvas);
        desk._rules(w, h, ink);
        desk._at(w - 72 * k, h - 3, k * .71, () => desk._quill(.98), angle: .35);
        if (side) {
          desk._at(52, h - 31, k, () => desk._letter(.91), angle: -.21);
          desk._at(w - 56, h - 13, k * .52, desk._lamp);
        } else {
          desk._at(21, h - 7, k * .64, () => desk._seal(.94));
        }
      case BookTheme.seasons:
        final pond = _Pond(canvas, size, dark, unit: 1);
        pond.shore(w, h - 8, 10);
        pond.at(w, h, 0, k * .87, () => pond.twig(edge.x > 0 ? Ornament.settings : Ornament.home));
        if (top) {
          pond.at(23, h - 8, .56, .31, pond.ginkgo);
        } else {
          pond.pad(14, h - 8, k);
          pond.pad(47, h - 5, k * .71);
          pond.at(71 * k, h - 26 * k, -.17, k * .67, () => pond.fish(.28));
        }
        if (side) {
          pond.at(14, h - 75, .12, .87, () {
            canvas.scale(-1, 1);
            pond.twig(Ornament.groups);
          });
          pond.at(w * .53, h - 80, .56, .61, pond.ginkgo);
          pond.at(w * .67, h - 34, -.48, .52, pond.maple);
        }
    }
    // 工具标签和目录文字经过的区域只保留淡影。
    canvas.drawRect(
      band,
      Paint()
        ..blendMode = BlendMode.dstIn
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Colors.transparent, Color(0x55ffffff), Colors.white],
          stops: [0, side ? .28 : .42, 1],
        ).createShader(band),
    );
    canvas.restore();
    canvas.restore();
  }
}
