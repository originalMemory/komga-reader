import 'package:material_ui/material_ui.dart';

class BookmarkRibbon extends StatelessWidget {
  final double height;
  final double width;
  final bool animate;

  const BookmarkRibbon({super.key, this.height = 33, this.width = 19, this.animate = true});

  static const pageInset = 5.0;
  static Size pageSize(double top) => top < 28 ? const Size(10, 23) : Size(14, top.clamp(28, 48));

  static Widget onPage(double top, {double inset = pageInset, bool animate = true}) {
    final size = pageSize(top);
    return Positioned(
      top: 0,
      right: inset,
      child: BookmarkRibbon(height: size.height, width: size.width, animate: animate),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final ribbon = CustomPaint(size: Size(width, height), painter: RibbonPainter(colors));
    if (!animate) return ribbon;
    if (MediaQuery.disableAnimationsOf(context)) return IgnorePointer(child: ribbon);
    return IgnorePointer(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: -height, end: 0),
        duration: const Duration(milliseconds: 470),
        curve: Curves.easeOutBack,
        builder: (_, dy, child) => Transform.translate(offset: Offset(0, dy), child: child),
        child: ribbon,
      ),
    );
  }
}

class RibbonPainter extends CustomPainter {
  final ColorScheme colors;
  const RibbonPainter(this.colors);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final path =
        Path()
          ..moveTo(0, -h * .2)
          ..lineTo(w, -h * .2)
          ..lineTo(w, h)
          ..lineTo(w / 2, h - w * .35)
          ..lineTo(0, h)
          ..close();
    canvas.drawShadow(path, Colors.black38, 2, false);
    canvas.drawPath(path, Paint()..color = colors.primary);
    final ink = Paint()..color = colors.onPrimary;
    final center = Offset(w / 2, h - w);
    canvas.drawPath(
      Path()
        ..moveTo(center.dx, center.dy - w * .26)
        ..relativeLineTo(w * .16, w * .26)
        ..relativeLineTo(-w * .16, w * .26)
        ..relativeLineTo(-w * .16, -w * .26)
        ..close(),
      ink,
    );
  }

  @override
  bool shouldRepaint(RibbonPainter old) => colors != old.colors;
}
