part of 'epub_bg_view.dart';

/// 窄处用主题印记，宽屏两端换成长饰，避免同一行反复出现相同图案。
class _FooterArt extends CustomPainter {
  final BookTheme theme;
  final Color ink;
  final Color accent;

  const _FooterArt(this.theme, this.ink, this.accent);

  factory _FooterArt.of(BuildContext context, {bool overlay = false}) {
    final theme = BookTheme.of(context);
    final colors = Theme.of(context).colorScheme;
    final dark = colors.brightness == Brightness.dark;
    final tone = switch (theme) {
      BookTheme.orrery || BookTheme.folio => dark ? colors.tertiary : Color.lerp(colors.onSurface, colors.tertiary, .48)!,
      _ => colors.primary,
    };
    return overlay
        ? _FooterArt(theme, Color.lerp(tone, Colors.white, .8)!, Colors.white)
        : _FooterArt(theme, tone, colors.tertiary);
  }

  Widget mark() => CustomPaint(size: const Size(12, 14), painter: this);

  Widget frame(Widget child, {double width = 16}) {
    // 漫画两侧的最小预留仍为 42，含两端各 16 的装饰及 5 的间隔。
    final end = CustomPaint(size: Size(width, 14), painter: this);
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: width > 16 ? 8 : 5,
      children: [
        end,
        Flexible(child: child),
        Transform.flip(flipX: true, child: end),
      ],
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (theme == BookTheme.plain) return;
    final line = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = ink;
    final highlight = Paint()..color = accent;
    if (size.width > 16) {
      canvas.translate(0, 7);
      canvas.scale(size.width / 28, 1);
      _flourish(canvas, line, fill, highlight);
      return;
    }
    canvas.translate(size.width - 6, 7);
    if (size.width > 12) canvas.drawLine(const Offset(-10, 0), const Offset(-6, 0), line);
    switch (theme) {
      case BookTheme.plain:
        break;
      case BookTheme.jade:
        canvas.drawPath(
          Path()
            ..moveTo(-4, 0)
            ..lineTo(0, -4)
            ..lineTo(4, 0)
            ..lineTo(0, 4)
            ..close(),
          line,
        );
        canvas.drawCircle(Offset.zero, 1.35, highlight);
        canvas.drawPath(
          Path()
            ..moveTo(-6, 2)
            ..relativeLineTo(3, 0)
            ..moveTo(3, -2)
            ..relativeLineTo(3, 0),
          line,
        );
      case BookTheme.orrery:
        canvas.drawPath(
          Path()
            ..moveTo(0, -6)
            ..quadraticBezierTo(.8, -.8, 5.5, 0)
            ..quadraticBezierTo(.8, .8, 0, 6)
            ..quadraticBezierTo(-.8, .8, -5.5, 0)
            ..quadraticBezierTo(-.8, -.8, 0, -6),
          fill,
        );
        canvas.drawCircle(Offset.zero, 1.1, highlight);
      case BookTheme.lantern:
        final lantern = Path()
          ..moveTo(0, -6)
          ..lineTo(4, -3)
          ..lineTo(3, 3)
          ..lineTo(0, 4)
          ..lineTo(-3, 3)
          ..lineTo(-4, -3)
          ..close();
        canvas.drawPath(lantern, highlight);
        canvas.drawPath(lantern, line);
        canvas.drawLine(const Offset(-5, -3), const Offset(5, -3), line);
        canvas.drawLine(const Offset(0, 4), const Offset(0, 6), line..strokeWidth = 1.8);
      case BookTheme.seasons:
        canvas.drawPath(
          Path()
            ..moveTo(-4, 3)
            ..quadraticBezierTo(-4, -4, 4, -4)
            ..quadraticBezierTo(4, 3, -4, 3),
          highlight,
        );
        canvas.drawLine(const Offset(-5, 4), const Offset(1, -1), line);
      case BookTheme.petal:
        for (int i = 0; i < 5; i++) {
          canvas.drawOval(const Rect.fromLTWH(-1.7, -5.6, 3.4, 4.6), fill);
          canvas.rotate(math.pi * 2 / 5);
        }
        canvas.drawCircle(Offset.zero, 1.4, highlight);
      case BookTheme.tide:
        canvas.drawPath(
          Path()
            ..moveTo(-1, 4)
            ..quadraticBezierTo(-9, -2, -3.5, -3.6)
            ..quadraticBezierTo(0, -7, 3.5, -3.6)
            ..quadraticBezierTo(9, -2, 1, 4)
            ..close()
            ..moveTo(0, 4)
            ..lineTo(-2.3, -2)
            ..moveTo(0, 4)
            ..lineTo(2.3, -2),
          line,
        );
        canvas.drawOval(const Rect.fromLTWH(-2, 4, 4, 1.8), highlight);
      case BookTheme.folio:
        canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-4.5, -6, 9, 2), const Radius.circular(.6)), fill);
        final nib = Path()
          ..fillType = PathFillType.evenOdd
          ..moveTo(-3, -3)
          ..lineTo(-4, 1)
          ..lineTo(0, 6)
          ..lineTo(4, 1)
          ..lineTo(3, -3)
          ..close()
          ..addOval(const Rect.fromLTWH(-1.1, -1.1, 2.2, 2.2));
        canvas.drawPath(nib, fill);
        canvas.drawLine(const Offset(0, 1), const Offset(0, 5), line..color = accent);
    }
  }

  void _flourish(Canvas canvas, Paint line, Paint fill, Paint highlight) {
    switch (theme) {
      case BookTheme.plain:
        break;
      case BookTheme.jade:
        final cloud = Path()
          ..moveTo(0, 1)
          ..lineTo(12, 1)
          ..cubicTo(7, 0, 11, -4, 14, -2)
          ..cubicTo(15, -7, 24, -5, 21, -1)
          ..quadraticBezierTo(20, 1, 18, -1)
          ..moveTo(16, 1)
          ..lineTo(27, 1)
          ..moveTo(7, 3.5)
          ..lineTo(20, 3.5);
        canvas.drawPath(
          cloud,
          line
            ..shader = LinearGradient(colors: [ink.withValues(alpha: 0), ink]).createShader(const Rect.fromLTWH(0, -5, 20, 10)),
        );

      case BookTheme.orrery:
        canvas.drawPath(
          Path()
            ..moveTo(0, 4)
            ..quadraticBezierTo(12, -5, 28, 0),
          line,
        );
        for (int i = 0; i < 5; i++) {
          final x = 5.0 + i * 4;
          final y = (i - 2) * (i - 2) * .33 - 1.75;
          canvas.drawLine(Offset(x, y), Offset(x - .5, y - (i.isEven ? 3 : 1.4)), line);
        }
        canvas.drawCircle(const Offset(24, 3), 1.45, highlight);
      case BookTheme.lantern:
        canvas.drawLine(const Offset(0, 1), const Offset(28, -2), line);
        for (final x in [7.0, 16.0]) {
          canvas.drawPath(
            Path()
              ..moveTo(x, 0)
              ..quadraticBezierTo(x - 2, -5, x - 7, -5)
              ..close()
              ..moveTo(x, 0)
              ..quadraticBezierTo(x - 3, 5, x - 8, 5)
              ..close(),
            fill,
          );
        }
        canvas.drawCircle(const Offset(23, -1.5), 2.5, highlight);
      case BookTheme.seasons:
        canvas.drawPath(
          Path()
            ..moveTo(0, 2)
            ..quadraticBezierTo(14, 4, 28, -3),
          line,
        );
        canvas.drawPath(
          Path()
            ..moveTo(10, 2)
            ..quadraticBezierTo(3, 2, 3, -4)
            ..quadraticBezierTo(10, -4, 10, 2)
            ..moveTo(16, 1)
            ..quadraticBezierTo(21, 0, 23, 5)
            ..quadraticBezierTo(17, 6, 16, 1),
          fill,
        );
        for (int i = 0; i < 5; i++) {
          final a = i * math.pi * 2 / 5;
          canvas.drawCircle(Offset(16 + 2 * math.cos(a), -2 + 2 * math.sin(a)), 1.4, highlight);
        }
        canvas.drawCircle(const Offset(16, -2), 1, fill);
        canvas.drawCircle(const Offset(26, 1), 1, highlight);
      case BookTheme.petal:
        canvas.drawPath(
          Path()
            ..moveTo(0, 3)
            ..quadraticBezierTo(12, 4, 28, 0)
            ..moveTo(12, 3)
            ..quadraticBezierTo(16, -1, 22, -3),
          line,
        );
        canvas.drawPath(
          Path()
            ..moveTo(11, 3)
            ..quadraticBezierTo(3, 1, 4, -4)
            ..quadraticBezierTo(10, -3, 11, 3)
            ..moveTo(17, 2)
            ..quadraticBezierTo(23, 1, 25, 5)
            ..quadraticBezierTo(19, 6, 17, 2),
          fill,
        );
        canvas.drawCircle(const Offset(22, -3), 1.6, highlight);
      case BookTheme.tide:
        canvas.drawPath(
          Path()
            ..moveTo(0, 0)
            ..cubicTo(11, -7, 15, 5, 27, 0)
            ..moveTo(5, 2)
            ..cubicTo(12, -1, 17, 7, 24, 4),
          line,
        );
        canvas.drawCircle(const Offset(19, -3), 1.7, line);
        canvas.drawCircle(const Offset(24, -5), 1.1, highlight);
      case BookTheme.folio:
        canvas.drawPath(
          Path()
            ..moveTo(0, -1.5)
            ..lineTo(26, -1.5)
            ..moveTo(5, 1.5)
            ..lineTo(26, 1.5),
          line,
        );
        canvas.drawPath(
          Path()
            ..moveTo(10, 0)
            ..lineTo(14, -4)
            ..lineTo(18, 0)
            ..lineTo(14, 4)
            ..close(),
          highlight,
        );
    }
  }

  @override
  bool shouldRepaint(_FooterArt old) => theme != old.theme || ink != old.ink || accent != old.accent;
}
