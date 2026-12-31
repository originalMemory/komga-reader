part of 'landscape.dart';

extension _FolioCat on _Folio {
  void _cat({
    double sit = 0,
    double tilt = 0,
    double gaze = 0,
    double blink = 0,
    double awake = 0,
    double paw = 0,
    double leap = 0,
    double tailLift = 0,
    double hip = 0,
    double stretch = 0,
    double compress = 0,
    double landing = 0,
  }) {
    const fur = Color(0xffd78440), stripe = Color(0xff883f25), edge = Color(0xff562619);
    _oval(21, -1, 62, 5, shadow.withValues(alpha: .35 * (1 - leap)));
    final kick = leap * (1 - landing);
    if (leap > 0) {
      _stroke(
        Path()
          ..moveTo(41, -15 - hip * .65)
          ..relativeLineTo(-4, 16)
          ..lineTo(43 + 21 * kick, -6 + 25 * kick - hip * .48),
        stripe,
        12,
      );
      _oval(43 + 21 * kick, -6 + 25 * kick - hip * .48, 7, 4, _Folio.cream);
    }
    canvas.save();
    canvas.scale(1 - .33 * sit + .10 * kick + .07 * compress, 1 - .19 * compress);
    canvas.skew(0, -hip / 88);
    _fill(
      Path()
        ..moveTo(-23, 0)
        ..cubicTo(-22, -33, 6, -58, 39, -52)
        ..quadraticBezierTo(78, -48, 78, -18)
        ..quadraticBezierTo(73, 1, 58, 0),
      fur,
    );
    _fill(
      Path()
        ..moveTo(-1, -38)
        ..cubicTo(25, -59, 62, -50, 68, -28)
        ..quadraticBezierTo(48, -45, 22, -27)
        ..lineTo(-13, -8),
      _Folio.gold,
    );
    for (int i = 0; i < 5; i++) {
      _at(
        7 + i * 12,
        -49 + (i - 2) * (i - 2) * 1.8,
        1,
        () => _fill(
          Path()
            ..moveTo(-4, 0)
            ..quadraticBezierTo(-9, 11, -2, 16)
            ..quadraticBezierTo(-4, 6, 2, 0),
          stripe,
        ),
        angle: (i - 1) * .21,
      );
    }
    canvas.restore();
    if (leap > 0) {
      _oval(51 + 3 * kick, -16 - hip * .57, 19, 17, fur.withValues(alpha: leap));
      _stroke(
        Path()
          ..moveTo(48, -27 - hip * .57)
          ..relativeQuadraticBezierTo(9, 2, 10, 10),
        stripe.withValues(alpha: .75 * leap),
        3,
      );
    }
    if (sit > 0) {
      _fill(
        Path()
          ..moveTo(-26, -3)
          ..lineTo(-25, -20 - 56 * sit)
          ..quadraticBezierTo(12, -30 - 66 * sit, 35, -21)
          ..lineTo(32, 0)
          ..close(),
        fur,
      );
      _oval(-10, -15 - 21 * sit, 13, 10 + 23 * sit, _Folio.cream);
      _oval(27, -13, 20, 13, fur);
      for (int i = 0; i < 3; i++) {
        _stroke(
          Path()
            ..moveTo(8, -23 - (23 + i * 8) * sit)
            ..relativeLineTo(10, 4),
          stripe.withValues(alpha: sit),
          3,
        );
      }
    }
    _oval(-15, -17 - 5 * awake - stretch * 4, 18, 15 + 5 * awake, fur);
    canvas.save();
    canvas.translate(-3 * awake - 8 * stretch, -10 * awake + 7 * compress - 4 * stretch);
    canvas.translate(9 * sit, -52 * sit);
    canvas.translate(-22, -20);
    canvas.rotate(-.12 * awake - .32 * stretch + .13 * compress + tilt);
    canvas.translate(22, 20);
    _fill(
      Path()
        ..moveTo(-44, -10)
        ..quadraticBezierTo(-49, -22, -42, -31)
        ..lineTo(-45 - 10 * compress, -49 + 8 * compress)
        ..quadraticBezierTo(-34, -47, -26, -39)
        ..lineTo(-14, -40)
        ..lineTo(-3 + 7 * compress, -54 + 7 * compress)
        ..quadraticBezierTo(4, -46, 0, -30)
        ..quadraticBezierTo(8, -7, -18, -3),
      fur,
    );
    _fill(
      Path()
        ..moveTo(-41, -45)
        ..lineTo(-37, -32)
        ..lineTo(-29, -38)
        ..close()
        ..moveTo(-11, -37)
        ..lineTo(-3, -49)
        ..lineTo(-3, -32),
      stripe,
    );
    _fill(
      Path()
        ..moveTo(-44, -15)
        ..quadraticBezierTo(-41, -3, -26, -3)
        ..quadraticBezierTo(-9, -5, -5, -17)
        ..quadraticBezierTo(-13, -11, -24, -19)
        ..quadraticBezierTo(-33, -13, -44, -15),
      _Folio.cream,
    );
    for (int i = 0; i < 3; i++) {
      _fill(
        Path()
          ..moveTo(-34.0 + 7 * i, -38)
          ..relativeLineTo(4, 10)
          ..relativeLineTo(2, -11),
        stripe,
      );
    }
    _stroke(
      Path()
        ..moveTo(-40, -22)
        ..relativeQuadraticBezierTo(5, 5, 10, 1)
        ..moveTo(-21, -22)
        ..relativeQuadraticBezierTo(6, 5, 11, -2)
        ..moveTo(-32, -12)
        ..relativeQuadraticBezierTo(3, 3, 6, -1)
        ..relativeQuadraticBezierTo(2, 3, 5, 1),
      edge,
      1.5,
    );
    _fill(
      Path()
        ..moveTo(-30, -17)
        ..relativeLineTo(4, 4)
        ..relativeLineTo(4, -5),
      edge,
    );
    _stroke(
      Path()
        ..moveTo(-36, -16)
        ..relativeLineTo(-17, -2)
        ..moveTo(-37, -13)
        ..relativeLineTo(-18, 2)
        ..moveTo(-14, -17)
        ..relativeLineTo(14, -5)
        ..moveTo(-14, -14)
        ..relativeLineTo(17, -1),
      _Folio.cream,
      .8,
    );
    if (awake > 0 && blink < 1) {
      for (final x in [-35.0, -15.0]) {
        _oval(x, -21, 4.3, 5 * awake * (1 - blink), edge);
        _oval(x + 1 + gaze * 2, -22, 1.4, 1.6 * awake * (1 - blink), _Folio.cream);
      }
    }
    canvas.restore();
    final near = Offset(-36 + 12 * sit - 20 * paw - 39 * kick - 28 * stretch, -3 + 20 * paw + 12 * kick + 30 * stretch);
    _stroke(
      Path()
        ..moveTo(-16, -10 - 38 * sit)
        ..quadraticBezierTo(-34, -3 + 11 * stretch, near.dx, near.dy),
      fur,
      11,
    );
    _oval(near.dx, near.dy, 11, 5, _Folio.cream);
    final far = Offset(-10 - 39 * kick - 26 * stretch, -4 + 26 * kick + 28 * stretch * stretch);
    canvas.drawLine(Offset(-5 + 6 * sit, -13 - 27 * sit), far, art._pen(fur, 1, 13));
    _oval(far.dx, far.dy, 14 - 5 * leap, 5, _Folio.cream);
    if (leap > 0) {
      final ankle = Offset(51 + 46 * kick - 16 * stretch, -8 + 22 * kick + 13 * stretch - hip * .3);
      _stroke(
        Path()
          ..moveTo(53, -19 - hip * .73)
          ..quadraticBezierTo(46 - 16 * stretch, -hip * .26, ankle.dx, ankle.dy),
        fur,
        15,
      );
      _oval(ankle.dx, ankle.dy, 8, 5, _Folio.cream.withValues(alpha: leap));
    }
    canvas.save();
    canvas.translate(6 * kick - 27 * sit, -hip * .9 + 16 * sit);
    final tail = Path()
      ..moveTo(68, -31)
      ..cubicTo(
        91 + 22 * tailLift + 26 * leap,
        1 - 5 * tailLift - 36 * leap,
        47 + 60 * tailLift + 12 * leap,
        -3 - 47 * tailLift,
        24 + 74 * tailLift + 14 * leap + 44 * sit,
        -9 - 46 * tailLift + 39 * sit,
      )
      ..relativeQuadraticBezierTo(-18, -6 - 15 * tailLift, -21, -3 - 13 * tailLift);
    _stroke(tail.shift(const Offset(0, 2)), stripe, 14);
    _stroke(tail, fur, 12);
    final curve = tail.computeMetrics().first;
    for (int i = 1; i <= 5; i++) {
      final mark = curve.getTangentForOffset(curve.length * i / 6)!;
      final normal = Offset(-mark.vector.dy, mark.vector.dx) * 4;
      canvas.drawLine(mark.position - normal, mark.position + normal, art._pen(stripe, 1, 3.8));
    }
    final tip = curve.getTangentForOffset(curve.length)!.position;
    _oval(tip.dx, tip.dy, 6, 5, _Folio.cream);
    canvas.restore();
  }
}
