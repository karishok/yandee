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
    'tree_1',
    'tree_2',
    'tree_3',
    'tree_4',
    'tree_5',
    'apple',
    'basket_empty',
    'basket_front',
    'kennel_empty',
    'kennel_peek',
    'kennel_out',
    'puppy_walk',
    'puppy_jump',
    'sky_day',
    'sky_night',
    'land_day',
    'land_night',
    'sun',
    'moon',
    'balloon_1',
    'balloon_2',
    'balloon_3',
    'balloon_pop',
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

/// A stand-in cup of tea, until the painted one comes: [steam] runs 0→1 in a
/// loop, [heat] is how much steam rises (0–1), [frost] how frosty the cup is
/// (0–1), and [cubes] are ice cubes (centre, size 0–1) on the 240 board.
class CupPainter extends CustomPainter {
  const CupPainter({required this.steam, required this.heat, required this.frost, required this.cubes});

  final double steam;
  final double heat;
  final double frost;
  final List<(Offset, double)> cubes;

  static const _ink = Color(0xFF6B4A33);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 240);
    final ink = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    // Saucer.
    final saucer = Rect.fromCenter(center: const Offset(118, 206), width: 190, height: 30);
    canvas.drawOval(saucer, Paint()..color = const Color(0xFFF3E6D0));
    canvas.drawOval(saucer, ink);

    // Handle, then the cup.
    final handle = Path()
      ..moveTo(176, 120)
      ..cubicTo(222, 112, 222, 180, 168, 172);
    canvas.drawPath(
        handle,
        Paint()
          ..color = _ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 16
          ..strokeCap = StrokeCap.round);
    canvas.drawPath(
        handle,
        Paint()
          ..color = const Color(0xFFE76F51)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10
          ..strokeCap = StrokeCap.round);
    final cup = Path()
      ..moveTo(48, 104)
      ..lineTo(188, 104)
      ..cubicTo(186, 170, 160, 204, 118, 204)
      ..cubicTo(76, 204, 50, 170, 48, 104)
      ..close();
    canvas.drawPath(cup, Paint()..color = const Color(0xFFE76F51));
    if (frost > 0) {
      canvas.drawPath(cup, Paint()..color = const Color(0xFFDDF1FF).withValues(alpha: .75 * frost));
      final spark = Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: frost);
      for (final p in const [Offset(76, 134), Offset(150, 128), Offset(112, 168), Offset(166, 160), Offset(90, 182)]) {
        canvas.drawCircle(p, 4, spark);
      }
    }
    canvas.drawPath(cup, ink);

    // Tea, seen from above.
    final tea = Rect.fromCenter(center: const Offset(118, 104), width: 140, height: 30);
    canvas.drawOval(tea, Paint()..color = const Color(0xFF9C5B2E));
    canvas.drawOval(tea, ink);

    for (final (centre, s) in cubes) {
      if (s <= 0) continue;
      final r = RRect.fromRectAndRadius(
          Rect.fromCenter(center: centre, width: 30 * s, height: 26 * s), Radius.circular(6 * s));
      canvas.drawRRect(r, Paint()..color = const Color(0xFFCDEBFA));
      canvas.drawRRect(
          r,
          Paint()
            ..color = const Color(0xFF6FA8C8)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2);
      canvas.drawCircle(centre + Offset(-6 * s, -5 * s), 3 * s, Paint()..color = const Color(0xFFFFFFFF));
    }

    // Steam: three wavy wisps rising and fading.
    if (heat > .01) {
      for (var i = 0; i < 3; i++) {
        final t = (steam + i / 3) % 1;
        final x = 88.0 + i * 30;
        final y = 90 - 60 * t;
        final wisp = Path()..moveTo(x, y + 30);
        for (var k = 1; k <= 6; k++) {
          wisp.lineTo(x + 7 * math.sin(k + t * math.pi * 2), y + 30 - k * 8);
        }
        canvas.drawPath(
          wisp,
          Paint()
            ..color = const Color(0xFFFFFFFF).withValues(alpha: heat * math.sin(math.pi * t) * .9)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 7
            ..strokeCap = StrokeCap.round,
        );
      }
    }
  }

  @override
  bool shouldRepaint(CupPainter old) => true;
}
