import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/common/ui/landscape.dart';

/// 只推迟等待提示，数据就绪时直接替换。
class DelayedLoading extends StatefulWidget {
  final Widget child;

  const DelayedLoading({super.key, required this.child});

  @override
  State<DelayedLoading> createState() => _DelayedLoadingState();
}

class _DelayedLoadingState extends State<DelayedLoading> {
  late final _delay = Future<void>.delayed(const Duration(milliseconds: 200));

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: _delay,
    builder: (_, snapshot) => snapshot.connectionState == ConnectionState.done ? widget.child : const SizedBox.shrink(),
  );
}

void _syncLoading(BuildContext context, AnimationController controller) {
  if (MediaQuery.disableAnimationsOf(context)) {
    controller.value = 0;
  } else if (!controller.isAnimating) {
    controller.repeat();
  }
}

class PageLoadingView extends StatelessWidget {
  const PageLoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _FlippingBook(),
            const SizedBox(height: 10),
            Text('加载中', style: TextStyle(fontSize: 13, letterSpacing: 2, color: colors.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}

class _FlippingBook extends StatefulWidget {
  final Color? ink;
  const _FlippingBook({this.ink});

  @override
  State<_FlippingBook> createState() => _FlippingBookState();
}

class _FlippingBookState extends State<_FlippingBook> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1250));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncLoading(context, _controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          const ThemeMark(Ornament.loading, size: Size(80, 22)),
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: CustomPaint(
              size: const Size(84, 62),
              painter: _BookPainter(_controller, widget.ink ?? Theme.of(context).colorScheme.primary),
            ),
          ),
        ],
      ),
    );
  }
}

class _BookPainter extends CustomPainter {
  final Animation<double> animation;
  final Color ink;

  _BookPainter(this.animation, this.ink) : super(repaint: animation);

  @override
  void paint(Canvas canvas, Size size) {
    final phase = animation.value * 2 * math.pi;
    final accent = Color.lerp(ink, Colors.white, .45)!;
    final paint = Paint();
    canvas.translate(size.width / 2, 0);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 58), width: 48 + 5 * math.cos(phase), height: 5),
      paint..color = ink.withValues(alpha: .14),
    );
    canvas.translate(0, 2 * math.cos(phase));

    Path page(double width, double lift) => Path()
      ..moveTo(0, 17)
      ..quadraticBezierTo(width * .42, 9 - lift, width, 12 - lift)
      ..relativeLineTo(0, 30)
      ..quadraticBezierTo(width * .42, 39 - lift, 0, 47)
      ..close();

    for (final side in [-1.0, 1.0]) {
      canvas.drawPath(page(side * 36, 0).shift(const Offset(0, 4)), paint..color = ink);
      canvas.drawPath(page(side * 33, 1), paint..color = accent);
      canvas.drawPath(page(side * 30, 3), paint..color = Color.lerp(accent, Colors.white, .8)!);
      for (final y in [19.0, 25.0, 31.0]) {
        canvas.drawLine(
          Offset(side * 7, y + 2),
          Offset(side * 23, y),
          Paint()
            ..color = accent
            ..strokeWidth = 2
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    final turn = Curves.easeInOut.transform(animation.value) * math.pi;
    final lift = math.sin(turn);
    final opacity = math.min(1.0, lift * 5);
    final sheet = page(30 * math.cos(turn), 3 + 9 * lift);
    canvas.drawPath(
      sheet,
      paint..color = Color.lerp(accent, Colors.white, .78 + .22 * lift)!.withValues(alpha: opacity),
    );
    canvas.drawPath(
      sheet,
      Paint()
        ..color = accent.withValues(alpha: opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(_BookPainter oldDelegate) => ink != oldDelegate.ink;
}

class ActionLoadingView extends StatelessWidget {
  final String message;
  final String? bookTitle;
  final int? step;
  final String detail;
  final int? progress;

  const ActionLoadingView(this.message, {super.key, this.bookTitle, this.step, this.detail = '', this.progress});

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primaryFixed;
    final fraction = progress == null ? null : progress! / 100;
    final current = step ?? 1;
    final steps = step == null ? 1 : 3;
    return Semantics(
      liveRegion: true,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: SizedBox(
          width: 292,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _FlippingBook(ink: accent),
              const SizedBox(height: 14),
              Text(
                bookTitle ?? message,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.w600),
              ),
              if (bookTitle != null) ...[
                const SizedBox(height: 22),
                Row(
                  children: [
                    if (steps > 1) ...[
                      Text(
                        '$current / $steps',
                        style: TextStyle(color: accent, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: Text(message, style: const TextStyle(fontSize: 14, color: Colors.white)),
                    ),
                    if (progress != null)
                      Text(
                        '$progress%',
                        style: TextStyle(
                          color: accent,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (var i = 1; i <= steps; i++) ...[
                      if (i > 1) const SizedBox(width: 5),
                      Expanded(
                        child: LinearProgressIndicator(
                          value: i == current ? fraction : (i < current ? 1 : 0),
                          semanticsLabel: i == current ? message : null,
                          minHeight: 5,
                          borderRadius: BorderRadius.circular(4),
                          backgroundColor: Colors.white24,
                          color: accent,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  detail,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Colors.white70,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class LoadingBooks extends StatefulWidget {
  final double size;
  final Color? color;

  const LoadingBooks({super.key, this.size = 20, this.color});

  @override
  State<LoadingBooks> createState() => _LoadingBooksState();
}

class _LoadingBooksState extends State<LoadingBooks> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncLoading(context, _controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tint = widget.color ?? Theme.of(context).colorScheme.primary;
    return RepaintBoundary(
      child: CustomPaint(size: Size.square(widget.size), painter: _SpinesPainter(_controller, tint)),
    );
  }
}

class _SpinesPainter extends CustomPainter {
  final Animation<double> animation;
  final Color tint;

  _SpinesPainter(this.animation, this.tint) : super(repaint: animation);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 48);
    final paint = Paint();
    for (var i = 0; i < 4; i++) {
      final t = ((animation.value - i * .13) * 2).clamp(0.0, 1.0);
      final jump = math.sin(t * math.pi);
      final height = const [23.0, 28.0, 21.0, 25.0][i];
      canvas.save();
      canvas.translate(6 + 11.0 * i, 40 - 9 * jump);
      canvas.rotate((i == 3 ? .18 : 0) - jump * .12);
      paint.color = Color.lerp(tint, Colors.white, .65 * jump)!;
      canvas.drawRRect(RRect.fromLTRBR(-4, -height, 4, 0, const Radius.circular(2)), paint);
      paint.color = Color.lerp(tint, Colors.black, .35)!;
      canvas.drawRect(Rect.fromLTWH(-4, -height + 4, 8, 2), paint);
      canvas.drawRect(const Rect.fromLTWH(-4, -5, 8, 2), paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_SpinesPainter oldDelegate) => oldDelegate.tint != tint;
}
