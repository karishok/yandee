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
    'cup_hot',
    'cup_cold',
    'ice_cube',
    'steam',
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
