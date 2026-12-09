import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// The pictures of the "Противоположности" game: painted cut-outs in the
/// style of the scenes (`assets/opposites/`, made by
/// `tool/prepare_opposites_art.py`), and the few things still drawn in code.
abstract final class OppositeArt {
  /// Every picture file the game uses.
  static const assets = [
    'train_engine',
    'wagon_green',
    'wagon_blue',
    'wagon_pink',
    'car',
    'snail',
    'tree',
    'bush',
    'apple',
    'apple_bitten',
    'basket_empty',
    'basket_front',
    'kennel',
    'kennel_puppy',
    'puppy',
    'sky_day',
    'sky_night',
    'land_day',
    'land_night',
    'sun',
    'moon',
    'cat_asleep',
    'cat_awake',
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
  const BalloonPainter(this.color, {this.inflate = 1, this.squash = 0});

  final Color color;

  /// 0 is a limp scrap of rubber at the knot, 1 is blown up full.
  final double inflate;

  /// Above 0 the body is a little wider and shorter, below 0 the other way.
  final double squash;

  static const _ink = Color(0xFF5A3E2B);

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn on a 240 square: the knot stays put and the body grows up from it.
    final k = size.width / 240;
    canvas.scale(k);
    const knot = Offset(120, 168);
    final ink = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final string = Path()
      ..moveTo(knot.dx, knot.dy + 5)
      ..cubicTo(108, 190, 132, 212, 120, 238);
    canvas.drawPath(string, ink..strokeWidth = 2);

    final full = inflate.clamp(0.0, 1.05);
    final h = (26 + 134 * full) * (1 - squash);
    // A little balloon is long and thin; a full one is round.
    final w = h * (.62 + .2 * full.clamp(0.0, 1.0)) * (1 + squash) / (1 - squash);
    final body = Path()
      ..moveTo(knot.dx, knot.dy)
      ..cubicTo(knot.dx - w * .72, knot.dy - h * .12, knot.dx - w * .7, knot.dy - h, knot.dx, knot.dy - h)
      ..cubicTo(knot.dx + w * .7, knot.dy - h, knot.dx + w * .72, knot.dy - h * .12, knot.dx, knot.dy)
      ..close();
    canvas.drawPath(body, Paint()..color = color);
    canvas.drawPath(body, ink..strokeWidth = 3);
    final tie = Path()
      ..moveTo(knot.dx - 6, knot.dy + 6)
      ..lineTo(knot.dx + 6, knot.dy + 6)
      ..lineTo(knot.dx, knot.dy - 1)
      ..close();
    canvas.drawPath(tie, Paint()..color = color);
    canvas.drawPath(tie, ink..strokeWidth = 2);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(knot.dx - w * .24, knot.dy - h * .74), width: w * .16, height: h * .18),
      Paint()..color = const Color(0x77FFFFFF),
    );
  }

  @override
  bool shouldRepaint(BalloonPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.inflate != inflate || oldDelegate.squash != squash;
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
