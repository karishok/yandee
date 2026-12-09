import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// The pictures of the "Противоположности" game: painted cut-outs in the
/// style of the scenes (`assets/opposites/`, made by
/// `tool/prepare_opposites_art.py`), and the few things still drawn in code.
abstract final class OppositeArt {
  /// Every picture file the game uses.
  static const assets = [
    'train_engine', 'wagon_green', 'wagon_blue', 'wagon_pink', 'car', 'snail', 'tree', 'bush', 'apple',
    'apple_bitten', 'basket_empty', 'basket_front', 'kennel', 'kennel_puppy', 'puppy', 'day', 'night',
    'cat_asleep', 'cat_awake',
  ];

  static String asset(String name) => 'assets/opposites/$name.webp';

  static Widget image(String name, {Alignment alignment = Alignment.bottomCenter}) => Image.asset(
        asset(name),
        fit: BoxFit.contain,
        alignment: alignment,
        filterQuality: FilterQuality.medium,
        excludeFromSemantics: true,
        gaplessPlayback: true,
      );
}

/// A toy balloon on its string, standing on the string's end at the
/// bottom centre — drawn in code until there is a painted one.
class BalloonPainter extends CustomPainter {
  const BalloonPainter(this.color);

  final Color color;

  static const _ink = Color(0xFF5A3E2B);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final string = Path()
      ..moveTo(w * .5, h * .72)
      ..cubicTo(w * .42, h * .8, w * .58, h * .9, w * .5, h);
    canvas.drawPath(string, Paint()..color = _ink..style = PaintingStyle.stroke..strokeWidth = w * .012);
    final body = Path()
      ..moveTo(w * .5, h * .72)
      ..cubicTo(w * .1, h * .64, w * .1, 0, w * .5, 0)
      ..cubicTo(w * .9, 0, w * .9, h * .64, w * .5, h * .72)
      ..close();
    canvas.drawPath(body, Paint()..color = color);
    canvas.drawPath(body, Paint()..color = _ink..style = PaintingStyle.stroke..strokeWidth = w * .02);
    final knot = Path()
      ..moveTo(w * .46, h * .75)
      ..lineTo(w * .54, h * .75)
      ..lineTo(w * .5, h * .71)
      ..close();
    canvas.drawPath(knot, Paint()..color = color);
    canvas.drawPath(knot, Paint()..color = _ink..style = PaintingStyle.stroke..strokeWidth = w * .012);
    canvas.drawOval(Rect.fromCenter(center: Offset(w * .36, h * .2), width: w * .1, height: h * .14),
        Paint()..color = const Color(0x77FFFFFF));
  }

  @override
  bool shouldRepaint(BalloonPainter oldDelegate) => oldDelegate.color != color;
}

/// The Zzz over a sleeping cat, floating up over and over: [t] runs 0→1
/// in a loop.
class ZzzPainter extends CustomPainter {
  const ZzzPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < 3; i++) {
      final p = (t + i / 3) % 1;
      final s = size.width * (.06 + .05 * p);
      final x = size.width * (.55 + .2 * p), y = size.height * (.4 - .38 * p);
      final alpha = p < .15 ? p / .15 : (p > .75 ? (1 - p) / .25 : 1.0);
      canvas.drawPath(
          Path()
            ..moveTo(x, y)
            ..lineTo(x + s, y)
            ..lineTo(x, y + s)
            ..lineTo(x + s, y + s),
          Paint()
            ..color = const Color(0xFF3F8FD8).withValues(alpha: alpha.clamp(0.0, 1.0))
            ..style = PaintingStyle.stroke
            ..strokeWidth = size.width * .016
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round);
    }
  }

  @override
  bool shouldRepaint(ZzzPainter oldDelegate) => oldDelegate.t != t;
}

/// Bits of a burst balloon flying out: [t] 0→1.
class BurstPainter extends CustomPainter {
  const BurstPainter(this.t, this.color);

  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final c = Offset(size.width / 2, size.height * .35);
    final paint = Paint()..color = color.withValues(alpha: 1 - t);
    for (var i = 0; i < 10; i++) {
      final d = Offset.fromDirection(i * math.pi / 5 + .3, size.width * .45 * t);
      canvas.drawCircle(c + d, size.width * .035 * (1 - t * .5), paint);
    }
  }

  @override
  bool shouldRepaint(BurstPainter oldDelegate) => oldDelegate.t != t;
}
