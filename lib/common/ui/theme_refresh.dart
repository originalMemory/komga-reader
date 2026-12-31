part of 'landscape.dart';

void configureRefreshIndicators() {
  er.EasyRefresh.defaultHeaderBuilder = () => const er.BuilderHeader(
    triggerOffset: 100,
    clamping: false,
    position: er.IndicatorPosition.above,
    springRebound: false,
    processedDuration: Duration(milliseconds: 450),
    builder: _refreshIndicator,
  );
  er.EasyRefresh.defaultFooterBuilder = () => const er.BuilderFooter(
    triggerOffset: 64,
    clamping: false,
    infiniteOffset: null, // 仅在主动上拉时加载。
    springRebound: false,
    processedDuration: Duration(milliseconds: 450),
    builder: _refreshIndicator,
  );
}

Widget _refreshIndicator(BuildContext context, er.IndicatorState state) {
  if (state.offset <= 0) return const SizedBox.shrink();
  final more = state.indicator is er.Footer;
  final reduced = MediaQuery.disableAnimationsOf(context);
  final label = switch (state.mode) {
    er.IndicatorMode.armed => more ? '松开加载' : '松开刷新',
    er.IndicatorMode.ready || er.IndicatorMode.processing => more ? '加载中' : '刷新中',
    er.IndicatorMode.processed || er.IndicatorMode.done => switch (state.result) {
      er.IndicatorResult.none => null,
      er.IndicatorResult.fail => more ? '加载失败' : '刷新失败',
      er.IndicatorResult.noMore => '没有更多了',
      er.IndicatorResult.success => more ? '加载完成' : '刷新完成',
    },
    _ => more ? '上拉加载更多' : '下拉刷新',
  };
  if (label == null) return const SizedBox.shrink();
  final colors = Theme.of(context).colorScheme;
  if (BookTheme.of(context) == BookTheme.plain) {
    return SizedBox(
      height: state.offset,
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            if (!reduced && state.mode == er.IndicatorMode.processing)
              const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2)),
            Text(label, style: TextStyle(color: colors.primary)),
          ],
        ),
      ),
    );
  }
  final art = _Scenery(BookTheme.of(context), colors.brightness == Brightness.dark, _Scene.panel);
  final pull = reduced ? 1.0 : (state.offset / state.actualTriggerOffset).clamp(0.0, 1.0);
  final inset = state.actualTriggerOffset - state.triggerOffset;
  final released = switch (state.mode) {
    er.IndicatorMode.ready || er.IndicatorMode.processing || er.IndicatorMode.processed || er.IndicatorMode.done => true,
    _ => false,
  };
  final scene = RepaintBoundary(
    child: RepeatingAnimationBuilder<double>(
      animatable: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 2100),
      paused: reduced || state.mode != er.IndicatorMode.processing,
      builder: (_, phase, _) {
        if (!more && art.style == BookTheme.lantern) {
          return _FoxRefresh(art, reduced ? 0 : pull, released && !reduced, phase);
        }
        return CustomPaint(size: more ? _RefreshArt.size / 2 : _RefreshArt.size, painter: _RefreshArt(art, pull, phase));
      },
    ),
  );
  final failed =
      state.result == er.IndicatorResult.fail &&
      (state.mode == er.IndicatorMode.processed || state.mode == er.IndicatorMode.done);
  return Container(
    height: state.offset,
    width: double.infinity,
    padding: more ? EdgeInsets.only(bottom: inset) : EdgeInsets.only(top: inset),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: more
          ? DecoratedBox(
              decoration: BoxDecoration(
                boxShadow: [BoxShadow(color: colors.surface.withValues(alpha: .92), blurRadius: 18, spreadRadius: 4)],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  scene,
                  Text(label, style: TextStyle(color: colors.primary, fontSize: 13, letterSpacing: 1)),
                ],
              ),
            )
          : Semantics(
              label: label,
              liveRegion: true,
              child: failed ? Icon(Icons.error_outline_rounded, color: colors.error) : scene,
            ),
    ),
  );
}

class _RefreshArt extends CustomPainter {
  static const size = Size(188, 68);
  final _Scenery art;
  final double pull, phase;
  const _RefreshArt(this.art, this.pull, this.phase);

  @override
  bool shouldRepaint(_RefreshArt old) => pull != old.pull || phase != old.phase || art.shouldRepaint(old.art);

  @override
  void paint(Canvas canvas, Size size) {
    final angle = phase * math.pi * 2;
    final drift = math.sin(angle);
    final lift = (1 - math.cos(angle)) / 2;
    canvas.save();
    final bounds = Offset.zero & _RefreshArt.size;
    canvas.scale(size.width / bounds.width);
    canvas.clipRect(bounds);
    final water = art.style == BookTheme.jade || art.style == BookTheme.tide;
    if (water) canvas.saveLayer(bounds, Paint());
    switch (art.style) {
      case BookTheme.plain:
        break;
      case BookTheme.lantern:
        _LanternArt(art, canvas).light(Offset(90 + drift * 9, 55 - pull * 26), .55, drift * .18);
      case BookTheme.jade:
        final river = _Jade(art, canvas);
        river.at(Offset(0, 80 - 12 * pull), .32, () => river._distance(588, 294, 0));
        canvas.drawCircle(const Offset(133, 20), 9 * pull, river.fill(river.light, .8));
        river.at(Offset(34 + 54 * pull + 15 * drift, 33 - lift * 6), .78, () => _crane(canvas, art.dark, _Crane.near));
        river.ripples(const Offset(106, 58), 28 + 16 * lift, .86);
      case BookTheme.orrery:
        art._constellation(canvas, const Offset(21, 57), .46);
        canvas.translate(94, 34);
        canvas.rotate(angle + (pull - 1) * math.pi);
        art._sphere(canvas, Offset.zero, 26, 1);
        art._moon(canvas, Offset.zero, 12, 1);
      case BookTheme.petal:
        final flowers = _Petal(art, canvas);
        flowers.at(const Offset(39, 11), () => flowers.peach(1), scale: .36 + .11 * pull, angle: .04 * drift);
        final fall = (phase + pull * .65) % 1;
        flowers.blossom(Offset(140 + drift * 10, 8 + fall * 54), 7, math.sin(fall * math.pi), tilt: drift);
      case BookTheme.tide:
        final sea = _TideView(art, canvas, bounds.width, 0);
        sea.at(
          Offset(92 + 11 * drift, 65 - 31 * pull - 9 * lift),
          .41,
          () => sea._whale(lift),
          angle: -.24 + drift * .2,
        );
        art._waves(canvas, bounds.width, 53 + 3 * drift, 16, art.ink, .64);
      case BookTheme.folio:
        final desk = _Folio(art, canvas);
        desk._at(87, 60, .36, () {
          for (final side in [-1.0, 1.0]) {
            desk._pageBlock(side);
            desk._pageLeaf(side, 0, true);
          }
          final turn = math.pi * ((phase + .35 * pull) % 1);
          desk._pageLeaf(math.cos(turn), math.sin(turn), false);
        });
        desk._at(106 + drift * 8, 47 - lift * 5, .52, () => desk._quill(1), angle: -.14 + drift * .1);
      case BookTheme.seasons:
        final pond = _Pond(canvas, _RefreshArt.size, art.dark, unit: 1);
        final winter = art.dark ? 1.0 : 0.0;
        final twig = Path()
          ..moveTo(165, 41)
          ..quadraticBezierTo(108, 56, 22, 57)
          ..moveTo(69, 55)
          ..quadraticBezierTo(48, 52, 36, 33);
        pond.branch(twig, 4, frost: .65 * winter);
        final sprig = art.dark ? pond.plum : pond.maple;
        pond.at(36, 32, -.7 + .15 * drift, .47, sprig);
        pond.at(51, 43, .35 - .15 * drift, .31, sprig);
        // 围绕脚下的栖枝轻摆，松手后偶尔舒展翅膀。
        final flight = 1 - pull;
        pond.at(95 + 32 * flight, 39 - 13 * flight, -.1 + .09 * drift, .8, () {
          pond.sparrow(winter, .5 * flight + .38 * lift, math.cos(angle * 3 + pull * math.pi * 6));
        });
    }
    if (water) {
      // 让山脚和波浪在边缘融入页面底画。
      canvas.scale(bounds.width / bounds.height, 1);
      final square = Offset.zero & Size.square(bounds.height);
      canvas.drawRect(
        square,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = const RadialGradient(
            colors: [Colors.white, Colors.transparent],
            stops: [.56, 1],
          ).createShader(square),
      );
      canvas.restore();
    }
    canvas.restore();
  }
}
