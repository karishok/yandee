import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// The pictures of the "Противоположности" game: painted cut-outs in the
/// style of the scenes (`assets/opposites/`, made by
/// `tool/prepare_opposites_art.py`), laid out on a 200 × 160 board.
///
/// Every picture stands on the same ground line of the same board, so the
/// two halves of a pair are to the same scale.
class OppositeArt extends StatelessWidget {
  const OppositeArt(this.sideId, {super.key, this.t = 0});

  /// [OppositeSide.id]: `big`, `small`, `long`…
  final String sideId;

  /// How far the picture's own little show has got, 0 to 1: the
  /// ladybird's flight, the sleeping cat's Zzz. 0 is at rest.
  final double t;

  static const board = Size(200, 160);

  /// The pictures this widget can draw.
  static const ids = {
    'big', 'small', 'long', 'short', 'fast', 'slow', 'tall', 'low', 'many', 'few',
    'whole', 'bitten', 'inside', 'outside', 'day', 'night', 'full', 'empty', 'asleep', 'awake',
  };

  /// Every picture file the game uses.
  static const assets = [
    'elephant', 'ladybug', 'ladybug_flying', 'leaf', 'train_engine', 'wagon_green', 'wagon_blue', 'wagon_pink',
    'car', 'snail', 'tree', 'bush', 'apple', 'apple_bitten', 'plate', 'apples_heap', 'basket_full', 'basket_empty',
    'kennel', 'kennel_puppy', 'puppy', 'day', 'night', 'cat_asleep', 'cat_awake',
  ];

  static String asset(String name) => 'assets/opposites/$name.webp';

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: board.width / board.height,
      child: FittedBox(
        child: SizedBox.fromSize(
          size: board,
          child: Stack(clipBehavior: Clip.none, children: _pieces()),
        ),
      ),
    );
  }

  /// [name] fitted into [rect] of the board, standing on its bottom edge.
  static Widget _pic(String name, Rect rect, {Alignment alignment = Alignment.bottomCenter}) => Positioned.fromRect(
        rect: rect,
        child: Image.asset(asset(name), fit: BoxFit.contain, alignment: alignment, filterQuality: FilterQuality.medium,
            excludeFromSemantics: true),
      );

  static const _ground = 152.0;

  List<Widget> _pieces() {
    switch (sideId) {
      case 'big':
        return [_pic('elephant', const Rect.fromLTRB(4, 8, 196, _ground))];
      case 'small':
        // A tap sends the ladybird up in a loop over its leaf and back.
        final flying = t > 0 && t < 1;
        final arc = math.sin(math.pi * t);
        final x = 100 + 40 * math.sin(2 * math.pi * t), y = 132 - 84 * arc;
        return [
          _pic('leaf', const Rect.fromLTRB(56, 120, 144, _ground + 4), alignment: Alignment.center),
          _pic(flying ? 'ladybug_flying' : 'ladybug', Rect.fromCenter(center: Offset(x, y), width: flying ? 40 : 28, height: 28),
              alignment: Alignment.center),
        ];
      case 'long':
        return _train(3);
      case 'short':
        return _train(1);
      case 'fast':
        return [_pic('car', const Rect.fromLTRB(14, 40, 186, _ground))];
      case 'slow':
        return [_pic('snail', const Rect.fromLTRB(22, 50, 178, _ground))];
      case 'tall':
        return [_pic('tree', const Rect.fromLTRB(40, 0, 160, _ground))];
      case 'low':
        return [_pic('bush', const Rect.fromLTRB(36, 96, 164, _ground))];
      case 'many':
        return [_pic('apples_heap', const Rect.fromLTRB(10, 12, 190, _ground + 4))];
      case 'few':
        return [
          _pic('plate', const Rect.fromLTRB(20, 118, 180, _ground + 4)),
          _pic('apple', const Rect.fromLTRB(78, 84, 122, 138)),
        ];
      case 'whole':
        return [_pic('apple', const Rect.fromLTRB(40, 14, 160, _ground))];
      case 'bitten':
        return [_pic('apple_bitten', const Rect.fromLTRB(40, 14, 160, _ground))];
      case 'inside':
        return [_pic('kennel_puppy', const Rect.fromLTRB(30, 8, 170, _ground))];
      case 'outside':
        return [
          _pic('kennel', const Rect.fromLTRB(2, 14, 128, _ground)),
          _pic('puppy', const Rect.fromLTRB(122, 56, 198, _ground)),
        ];
      case 'day':
        return [_scene('day')];
      case 'night':
        return [_scene('night')];
      case 'full':
        return [_pic('basket_full', const Rect.fromLTRB(36, 6, 164, _ground))];
      case 'empty':
        return [_pic('basket_empty', const Rect.fromLTRB(36, 6, 164, _ground))];
      case 'asleep':
        return [
          _pic('cat_asleep', const Rect.fromLTRB(24, 46, 156, _ground)),
          Positioned.fill(child: CustomPaint(painter: _Zzz(t))),
        ];
      case 'awake':
        return [_pic('cat_awake', const Rect.fromLTRB(40, 6, 160, _ground))];
    }
    return const [];
  }

  /// The engine on the left, [wagons] wagons coupled behind it.
  static List<Widget> _train(int wagons) {
    const engine = Size(52, 39), wagon = Size(54, 30), overlap = 5.0;
    final width = engine.width + wagons * (wagon.width - overlap);
    final x0 = 100 - width / 2;
    const colours = ['wagon_green', 'wagon_blue', 'wagon_pink'];
    return [
      for (var i = wagons - 1; i >= 0; i--)
        _pic(colours[i],
            Rect.fromLTWH(x0 + engine.width - overlap + i * (wagon.width - overlap), _ground - wagon.height, wagon.width, wagon.height)),
      _pic('train_engine', Rect.fromLTWH(x0, _ground - engine.height, engine.width, engine.height)),
    ];
  }

  /// Day or night: a whole little picture, with rounded corners.
  static Widget _scene(String name) => Positioned(
        left: 20,
        top: 0,
        width: 160,
        height: 160,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.asset(asset(name), fit: BoxFit.cover, filterQuality: FilterQuality.medium, excludeFromSemantics: true),
        ),
      );
}

/// The Zzz over the sleeping cat: a tap sends them floating up and away,
/// and new ones settle back.
class _Zzz extends CustomPainter {
  _Zzz(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final lift = t >= 1 ? 0.0 : t;
    for (final (x, y, s) in const [(118.0, 54.0, 10.0), (134.0, 34.0, 14.0), (154.0, 10.0, 18.0)]) {
      final alpha = lift == 0 ? 1.0 : (lift < .6 ? 1 - lift / .6 : (lift - .6) / .4);
      final dx = x + (lift < .6 ? 18 * lift : 0), dy = y - (lift < .6 ? 40 * lift : 0);
      canvas.drawPath(
          Path()
            ..moveTo(dx, dy)
            ..lineTo(dx + s, dy)
            ..lineTo(dx, dy + s)
            ..lineTo(dx + s, dy + s),
          Paint()
            ..color = const Color(0xFF3F8FD8).withValues(alpha: alpha.clamp(0.0, 1.0))
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.5
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round);
    }
  }

  @override
  bool shouldRepaint(_Zzz oldDelegate) => oldDelegate.t != t;
}
