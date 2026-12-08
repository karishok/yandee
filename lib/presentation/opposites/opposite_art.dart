import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// The pictures of the "Противоположности" game, drawn in code (like the
/// pieces of «Фигурки») so they stay crisp at any size and cost no assets.
///
/// Every picture is drawn on the same 200 × 160 board, standing on the
/// same ground line, so the two halves of a pair are to the same scale:
/// the big ball really is bigger than the small one.
class OppositeArt extends StatelessWidget {
  const OppositeArt(this.sideId, {super.key, this.t = 0});

  /// How far the picture's own little show has got, 0 to 1: a ladybird's
  /// flight, twinkling stars, the Zzz of a sleeping cat. 0 is at rest.
  final double t;

  /// [OppositeSide.id]: `big`, `small`, `long`…
  final String sideId;

  static const board = Size(200, 160);

  /// The pictures this widget can draw.
  static const ids = {
    'big', 'small', 'long', 'short', 'fast', 'slow', 'tall', 'low', 'many', 'few',
    'whole', 'bitten', 'inside', 'outside', 'day', 'night', 'full', 'empty', 'asleep', 'awake',
  };

  @override
  Widget build(BuildContext context) =>
      AspectRatio(aspectRatio: board.width / board.height, child: CustomPaint(painter: _ArtPainter(sideId, t)));
}

const _ink = Color(0xFF4A3B30);
const _red = Color(0xFFE2553F);
const _blue = Color(0xFF3F8FD8);
const _yellow = Color(0xFFF6C447);
const _green = Color(0xFF5DAA4F);
const _orange = Color(0xFFF08A3A);
const _pink = Color(0xFFEF8FB0);
const _brown = Color(0xFFA8703F);
const _white = Color(0xFFFFFBF4);
const _grey = Color(0xFF9C9690);
const _lightBlue = Color(0xFF9FD6F0);
const _shadow = Color(0x22000000);

/// Where everything stands.
const _ground = 150.0;

class _ArtPainter extends CustomPainter {
  _ArtPainter(this.id, this.t);

  final String id;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final k = math.min(size.width / OppositeArt.board.width, size.height / OppositeArt.board.height);
    canvas
      ..save()
      ..translate((size.width - OppositeArt.board.width * k) / 2, (size.height - OppositeArt.board.height * k) / 2)
      ..scale(k);
    final c = _Pen(canvas);
    switch (id) {
      case 'big':
        _elephant(c);
      case 'small':
        _ladybug(c, t);
      case 'long':
        _train(c, 3);
      case 'short':
        _train(c, 1);
      case 'fast':
        _car(c);
      case 'slow':
        _snail(c);
      case 'tall':
        _tree(c);
      case 'low':
        _bush(c);
      case 'many':
        _apples(c, many: true, t: t);
      case 'few':
        _apples(c, many: false);
      case 'whole':
        _bigApple(c, bitten: false);
      case 'bitten':
        _bigApple(c, bitten: true);
      case 'inside':
        _kennel(c, inside: true, t: t);
      case 'outside':
        _kennel(c, inside: false);
      case 'day':
        _sky(c, day: true, t: t);
      case 'night':
        _sky(c, day: false, t: t);
      case 'full':
        _basket(c, full: true, t: t);
      case 'empty':
        _basket(c, full: false);
      case 'asleep':
        _catAsleep(c, t);
      case 'awake':
        _cat(c, fat: true);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ArtPainter oldDelegate) => oldDelegate.id != id || oldDelegate.t != t;
}

/// Fills shapes and outlines them in the same soft dark ink.
class _Pen {
  _Pen(this.canvas);

  final Canvas canvas;

  void shape(Path path, Color color, {double line = 3}) {
    canvas.drawPath(path, Paint()..color = color);
    if (line > 0) outline(path, width: line);
  }

  void outline(Path path, {double width = 3, Color color = _ink}) => canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round);

  void fill(Path path, Color color) => canvas.drawPath(path, Paint()..color = color);

  void circle(Offset center, double r, Color color, {double line = 3}) =>
      shape(Path()..addOval(Rect.fromCircle(center: center, radius: r)), color, line: line);

  void dot(Offset center, double r, [Color color = _ink]) => canvas.drawCircle(center, r, Paint()..color = color);

  void rrect(Rect rect, double radius, Color color, {double line = 3}) =>
      shape(Path()..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius))), color, line: line);

  /// A soft shadow on the ground under something [width] wide.
  void groundShadow(double centerX, double width) => canvas.drawOval(
      Rect.fromCenter(center: Offset(centerX, _ground + 2), width: width, height: math.max(6, width * .12)),
      Paint()..color = _shadow);

  void highlight(Offset center, double width, double height) => canvas.drawOval(
      Rect.fromCenter(center: center, width: width, height: height), Paint()..color = const Color(0x88FFFFFF));
}

// ------------------------------------------------------------- the pictures

void _train(_Pen c, int wagons) {
  const engine = 54.0, wagon = 40.0, gap = 6.0;
  final width = engine + wagons * (wagon + gap);
  final x0 = 100 - width / 2;
  const wheelY = _ground - 10;
  // Rails.
  c.canvas.drawLine(Offset(x0 - 8, _ground), Offset(x0 + width + 8, _ground),
      Paint()..color = _ink..strokeWidth = 3..strokeCap = StrokeCap.round);
  // Wagons behind the engine, to its right.
  const colors = [_green, _blue, _pink];
  for (var i = 0; i < wagons; i++) {
    final left = x0 + engine + gap + i * (wagon + gap);
    c.canvas.drawLine(Offset(left - gap - 1, wheelY - 8), Offset(left + 1, wheelY - 8),
        Paint()..color = _ink..strokeWidth = 3);
    c.rrect(Rect.fromLTWH(left, wheelY - 34, wagon, 26), 4, colors[i % colors.length]);
    c.rrect(Rect.fromLTWH(left + 6, wheelY - 29, wagon - 12, 9), 3, const Color(0x55FFFFFF), line: 0);
    for (final wx in [left + 10, left + wagon - 10]) {
      c.circle(Offset(wx, wheelY), 8, _ink, line: 0);
      c.dot(Offset(wx, wheelY), 3, _grey);
    }
  }
  // The engine: boiler in front (left), cab behind.
  c.rrect(Rect.fromLTWH(x0 + 10, wheelY - 50, 10, 18), 2, _ink, line: 0); // chimney
  c.rrect(Rect.fromLTWH(x0 + 6, wheelY - 54, 18, 6), 2, _ink, line: 0);
  c.rrect(Rect.fromLTWH(x0, wheelY - 34, 34, 26), 6, _red);
  c.rrect(Rect.fromLTWH(x0 + 30, wheelY - 52, 24, 44), 4, _orange);
  c.rrect(Rect.fromLTWH(x0 + 27, wheelY - 58, 30, 8), 3, _red);
  c.rrect(Rect.fromLTWH(x0 + 36, wheelY - 46, 13, 13), 3, _lightBlue, line: 2);
  for (final (wx, r) in [(x0 + 10, 8.0), (x0 + 40, 10.0)]) {
    c.circle(Offset(wx, wheelY - (r - 8)), r, _ink, line: 0);
    c.dot(Offset(wx, wheelY - (r - 8)), 3.5, _grey);
  }
}

void _car(_Pen c) {
  c.groundShadow(108, 120);
  // Speed lines behind (left).
  for (final (y, len) in [(92.0, 26.0), (110.0, 34.0), (128.0, 22.0)]) {
    c.canvas.drawLine(Offset(40 - len, y), Offset(40, y),
        Paint()..color = const Color(0xFFB8B0A8)..strokeWidth = 4..strokeCap = StrokeCap.round);
  }
  final body = Path()
    ..moveTo(50, _ground - 14)
    ..lineTo(50, 104)
    ..quadraticBezierTo(50, 96, 60, 96)
    ..lineTo(78, 96)
    ..lineTo(96, 72)
    ..lineTo(134, 72)
    ..lineTo(152, 96)
    ..lineTo(168, 98)
    ..quadraticBezierTo(178, 100, 178, 110)
    ..lineTo(178, _ground - 14)
    ..close();
  c.shape(body, _red);
  c.shape(
      Path()
        ..moveTo(86, 96)
        ..lineTo(100, 78)
        ..lineTo(112, 78)
        ..lineTo(112, 96)
        ..close(),
      _lightBlue,
      line: 2);
  c.shape(
      Path()
        ..moveTo(120, 96)
        ..lineTo(120, 78)
        ..lineTo(131, 78)
        ..lineTo(143, 96)
        ..close(),
      _lightBlue,
      line: 2);
  c.dot(const Offset(172, 108), 4, _yellow);
  for (final x in [78.0, 150.0]) {
    c.circle(Offset(x, _ground - 13), 13, _ink, line: 0);
    c.dot(Offset(x, _ground - 13), 5, _grey);
  }
}

void _snail(_Pen c) {
  c.groundShadow(100, 130);
  final body = Path()
    ..moveTo(40, _ground)
    ..lineTo(40, 126)
    ..quadraticBezierTo(40, 112, 54, 112)
    ..lineTo(150, 128)
    ..quadraticBezierTo(170, 134, 172, _ground)
    ..close();
  // Feelers.
  for (final (dx, dy) in [(36.0, 78.0), (52.0, 74.0)]) {
    c.outline(Path()..moveTo(50, 116)..lineTo(dx, dy), width: 3);
    c.dot(Offset(dx, dy), 4.5);
  }
  c.shape(body, const Color(0xFFB6D98A));
  c.dot(const Offset(52, 124), 3);
  c.outline(Path()..moveTo(44, 134)..quadraticBezierTo(48, 138, 54, 136), width: 2);
  const shell = Offset(112, 102);
  c.circle(shell, 38, _orange);
  final spiral = Path()..moveTo(shell.dx, shell.dy);
  for (var a = 0.0; a < math.pi * 4.2; a += .2) {
    final r = 3 + a * 2.4;
    spiral.lineTo(shell.dx + math.cos(a) * r, shell.dy + math.sin(a) * r);
  }
  c.outline(spiral, width: 3);
}

// ------------------------------------------------------- the newer pictures

const _elephantGrey = Color(0xFFA9B4C2);
const _fur = Color(0xFFF4E3C8);

/// The outline of several overlapping ovals, as one shape.
Path _blob(List<Rect> ovals) => ovals
    .map((rect) => Path()..addOval(rect))
    .reduce((a, b) => Path.combine(PathOperation.union, a, b));

Path _ellipse(double cx, double cy, double w, double h) =>
    Path()..addOval(Rect.fromCenter(center: Offset(cx, cy), width: w, height: h));

/// A big elephant, filling the board: «Большой» without a comparison.
void _elephant(_Pen c) {
  c.groundShadow(104, 150);
  c.outline(Path()..moveTo(168, 92)..quadraticBezierTo(182, 104, 176, 120), width: 4); // tail
  for (final x in [74.0, 96.0, 130.0, 152.0]) {
    c.rrect(Rect.fromLTRB(x - 11, 104, x + 11, _ground), 8, _elephantGrey);
  }
  c.shape(_ellipse(114, 92, 116, 76), _elephantGrey);
  final trunk = Path()
    ..moveTo(40, 82)
    ..cubicTo(22, 96, 18, 124, 22, 138)
    ..quadraticBezierTo(24, 146, 32, 142)
    ..cubicTo(32, 126, 40, 110, 58, 100)
    ..close();
  c.shape(trunk, _elephantGrey);
  c.circle(const Offset(56, 70), 32, _elephantGrey);
  c.shape(_ellipse(84, 72, 40, 54), _elephantGrey);
  c.fill(_ellipse(84, 72, 26, 38), const Color(0xFFF2B8C6));
  c.dot(const Offset(48, 64), 4.5);
  c.dot(const Offset(49.5, 62.5), 1.5, _white);
  c.fill(_ellipse(38, 76, 8, 5), const Color(0x66EF8FB0));
}

/// A ladybird on a leaf: as small a creature as a child knows.
void _ladybug(_Pen c, double t) {
  final leaf = Path()
    ..moveTo(52, _ground - 4)
    ..quadraticBezierTo(100, 112, 150, _ground - 4)
    ..quadraticBezierTo(100, _ground + 10, 52, _ground - 4)
    ..close();
  c.shape(leaf, _green);
  c.outline(Path()..moveTo(58, _ground - 4)..lineTo(144, _ground - 4), width: 2, color: const Color(0xFF3F8A45));
  // A tap sends it up in a loop over the leaf and back down.
  final arc = math.sin(math.pi * t);
  final center = Offset(100 + 40 * math.sin(2 * math.pi * t), 128 - 80 * arc);
  if (t > 0 && t < 1) {
    for (final side in [-1.0, 1.0]) {
      c.fill(_ellipse(center.dx + side * 10, center.dy - 12, 16, 22), const Color(0x99FFFFFF));
    }
  }
  c.circle(center + const Offset(-15, 0), 8, _ink, line: 0);
  c.circle(center, 15, _red);
  c.canvas.drawLine(center + const Offset(0, -15), center + const Offset(0, 15), Paint()..color = _ink..strokeWidth = 2);
  for (final d in const [Offset(-7, -6), Offset(7, -5), Offset(-6, 7), Offset(8, 7)]) {
    c.dot(center + d, 3);
  }
  c.dot(center + const Offset(-18, -2), 1.6, _white);
}

void _tree(_Pen c) {
  c.groundShadow(100, 80);
  c.rrect(const Rect.fromLTRB(91, 70, 109, _ground), 3, _brown);
  final crown = _blob(const [
    Rect.fromLTWH(62, 2, 76, 60),
    Rect.fromLTWH(46, 34, 60, 50),
    Rect.fromLTWH(94, 34, 60, 50),
    Rect.fromLTWH(66, 46, 68, 44),
  ]);
  c.shape(crown, _green);
  c.fill(_ellipse(84, 26, 18, 12), const Color(0x44FFFFFF));
}

void _bush(_Pen c) {
  c.groundShadow(100, 120);
  final bush = _blob(const [
    Rect.fromLTWH(48, 116, 44, 36),
    Rect.fromLTWH(74, 106, 52, 46),
    Rect.fromLTWH(108, 116, 44, 36),
  ]);
  c.shape(bush, _green);
  for (final p in const [Offset(70, 130), Offset(98, 122), Offset(128, 132), Offset(110, 140)]) {
    c.circle(p, 4, _red, line: 1.5);
  }
}

void _cat(_Pen c, {required bool fat}) {
  const ginger = Color(0xFFF2A65A);
  final w = fat ? 116.0 : 46.0;
  final headR = fat ? 30.0 : 24.0;
  c.groundShadow(100, w + 20);
  c.outline(Path()..moveTo(100 + w / 2 - 6, 142)..quadraticBezierTo(100 + w / 2 + 30, 140, 100 + w / 2 + 22, 104), width: 10);
  c.outline(Path()..moveTo(100 + w / 2 - 6, 142)..quadraticBezierTo(100 + w / 2 + 30, 140, 100 + w / 2 + 22, 104), width: 6, color: ginger);
  c.shape(_ellipse(100, 112, w, 78), ginger);
  c.fill(_ellipse(100, 120, w * .5, 46), const Color(0xFFFFE3C4));
  for (final x in [-1.0, 1.0]) {
    c.shape(_ellipse(100 + x * w * .2, _ground - 4, fat ? 26 : 14, 10), ginger, line: 2.5);
  }
  final headY = 70.0 - (fat ? 0 : 6);
  for (final side in [-1.0, 1.0]) {
    c.shape(
        Path()
          ..moveTo(100 + side * headR * .9, headY - headR * .2)
          ..lineTo(100 + side * headR * .75, headY - headR * 1.3)
          ..lineTo(100 + side * headR * .15, headY - headR * .85)
          ..close(),
        ginger);
  }
  c.circle(Offset(100, headY), headR, ginger);
  for (final side in [-1.0, 1.0]) {
    c.dot(Offset(100 + side * headR * .38, headY - 3), 3.6);
    for (final dy in [-2.0, 4.0]) {
      c.outline(Path()..moveTo(100 + side * headR * .45, headY + 8)..lineTo(100 + side * (headR + 12), headY + 6 + dy), width: 1.3);
    }
  }
  c.shape(Path()..moveTo(96, headY + 5)..lineTo(104, headY + 5)..lineTo(100, headY + 10)..close(), _pink, line: 1.5);
  // Stripes on the forehead.
  for (final dx in [-6.0, 0.0, 6.0]) {
    c.outline(Path()..moveTo(100 + dx, headY - headR * .9)..lineTo(100 + dx * .8, headY - headR * .55), width: 2.5, color: const Color(0xFFC9762E));
  }
}

void _apple(_Pen c, Offset at, double r) {
  c.outline(Path()..moveTo(at.dx, at.dy - r * .8)..quadraticBezierTo(at.dx + 2, at.dy - r * 1.3, at.dx + 4, at.dy - r * 1.4), width: 3);
  final apple = Path()
    ..moveTo(at.dx, at.dy - r * .75)
    ..cubicTo(at.dx + r * 1.3, at.dy - r * 1.3, at.dx + r * 1.3, at.dy + r, at.dx, at.dy + r)
    ..cubicTo(at.dx - r * 1.3, at.dy + r, at.dx - r * 1.3, at.dy - r * 1.3, at.dx, at.dy - r * .75)
    ..close();
  c.shape(apple, _red, line: 2.5);
  c.shape(_ellipse(at.dx + r * .45, at.dy - r * 1.05, r * .7, r * .35), _green, line: 1.5);
  c.fill(_ellipse(at.dx - r * .4, at.dy - r * .25, r * .3, r * .5), const Color(0x66FFFFFF));
}

void _apples(_Pen c, {required bool many, double t = 0}) {
  c.shape(_ellipse(100, _ground - 4, 170, 22), _white);
  const r = 15.0;
  final spots = many
      ? const [
          Offset(46, 128), Offset(78, 130), Offset(110, 131), Offset(142, 129), Offset(166, 126),
          Offset(62, 102), Offset(94, 104), Offset(126, 103), Offset(152, 100),
          Offset(78, 76), Offset(110, 77), Offset(138, 74), Offset(96, 50), Offset(124, 50),
        ]
      : const [Offset(100, 128)];
  // A tap makes them hop one after another, like counting.
  for (final (i, p) in spots.indexed) {
    final local = (t * 1.6 - i * .045).clamp(0.0, 1.0);
    final local2 = local >= 1 ? 0.0 : local;
    _apple(c, p - Offset(0, 14 * math.sin(math.pi * local2 * 1.0).abs() * (local2 > 0 ? 1 : 0)), r);
  }
}

/// A puppy sitting, front view, its paws at [base], [k] times full size.
void _puppy(_Pen c, Offset base, double k, {bool headOnly = false}) {
  Offset at(double x, double y) => base + Offset(x * k, -y * k);
  Path oval(double x, double y, double w, double h) => Path()
    ..addOval(Rect.fromCenter(center: at(x, y), width: w * k, height: h * k));
  if (!headOnly) {
    c.shape(oval(0, 32, 66, 62), _fur);
    for (final x in [-10.0, 10.0]) {
      c.shape(
          Path()..addRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: at(x, 15), width: 14 * k, height: 30 * k), Radius.circular(7 * k))),
          _fur);
    }
  }
  for (final side in [-1.0, 1.0]) {
    c.shape(oval(side * 26, 76, 17, 34), _brown);
  }
  c.shape(oval(0, 82, 58, 58), _fur);
  c.fill(oval(11, 89, 16, 14), const Color(0xFFD9A46A));
  c.shape(oval(0, 69, 30, 20), const Color(0xFFFFF7EA), line: 0);
  c.shape(oval(0, 75, 11, 7), _ink, line: 0);
  for (final x in [-11.0, 11.0]) {
    c.dot(at(x, 87), 3.8 * k);
    c.dot(at(x + 1.2, 88.2), 1.2 * k, _white);
  }
  c.fill(oval(0, 59, 8, 9), _pink);
}

/// A kennel; the puppy is in it, looking out, or sitting beside it.
void _kennel(_Pen c, {required bool inside, double t = 0}) {
  c.groundShadow(inside ? 88 : 110, 160);
  const red = Color(0xFFC9583C);
  c.rrect(const Rect.fromLTRB(28, 82, 132, _ground), 3, red);
  for (final y in [98.0, 114.0, 130.0]) {
    c.canvas.drawLine(Offset(28, y), Offset(132, y), Paint()..color = const Color(0x33000000)..strokeWidth = 2);
  }
  c.shape(Path()..moveTo(18, 88)..lineTo(80, 36)..lineTo(142, 88)..close(), const Color(0xFF8E4A35));
  final door = Path()
    ..moveTo(58, _ground)
    ..lineTo(58, 116)
    ..arcToPoint(const Offset(102, 116), radius: const Radius.circular(22))
    ..lineTo(102, _ground)
    ..close();
  c.shape(door, const Color(0xFF3B2A22));
  if (inside) {
    c.canvas.save();
    c.canvas.clipPath(door);
    // A tap: the puppy pops its head out of the door and ducks back.
    _puppy(c, Offset(80, 176 - 14 * math.sin(math.pi * t)), .62, headOnly: true);
    c.canvas.restore();
    c.outline(door);
  } else {
    _puppy(c, const Offset(164, _ground), .62);
  }
}

/// A window on the world: a little house under the sun, or under the moon.
void _sky(_Pen c, {required bool day, double t = 0}) {
  final frame = RRect.fromRectAndRadius(const Rect.fromLTRB(14, 6, 186, _ground), const Radius.circular(16));
  c.canvas.save();
  c.canvas.clipRRect(frame);
  c.canvas.drawRRect(frame, Paint()..color = day ? const Color(0xFFBFE6F7) : const Color(0xFF26315C));
  if (day) {
    // A tap makes the sun shine: its rays turn and reach out.
    final glow = math.sin(math.pi * t);
    for (var i = 0; i < 10; i++) {
      final d = Offset.fromDirection(i * math.pi / 5 + t * math.pi / 2.5, 1);
      c.canvas.drawLine(const Offset(140, 44) + d * 30, const Offset(140, 44) + d * (40 + 12 * glow),
          Paint()..color = _yellow..strokeWidth = 4..strokeCap = StrokeCap.round);
    }
    c.circle(const Offset(140, 44), 22, _yellow);
    c.fill(_blob(const [Rect.fromLTWH(34, 34, 30, 22), Rect.fromLTWH(50, 26, 34, 30), Rect.fromLTWH(70, 36, 28, 20)]), _white);
  } else {
    final moon = Path.combine(PathOperation.difference, _ellipse(140, 44, 44, 44), _ellipse(154, 36, 40, 40));
    c.shape(moon, const Color(0xFFFFE9A8), line: 0);
    // A tap makes the stars twinkle, one after another.
    for (final (n, p) in const [Offset(40, 30), Offset(76, 22), Offset(104, 54), Offset(60, 64), Offset(170, 90), Offset(30, 84)].indexed) {
      final local = (t * 1.5 - n * .1).clamp(0.0, 1.0);
      final twinkle = 1 + .9 * math.sin(math.pi * local);
      final star = Path();
      for (var i = 0; i < 10; i++) {
        final r = (i.isEven ? 6.0 : 2.5) * twinkle;
        final a = -math.pi / 2 + i * math.pi / 5;
        final q = p + Offset(math.cos(a) * r, math.sin(a) * r);
        i == 0 ? star.moveTo(q.dx, q.dy) : star.lineTo(q.dx, q.dy);
      }
      c.fill(star..close(), const Color(0xFFFFE9A8));
    }
  }
  c.fill(_ellipse(100, 170, 260, 90), day ? _green : const Color(0xFF2F5A3A));
  // A little house on the hill; at night its window glows.
  c.rrect(const Rect.fromLTRB(70, 98, 110, 132), 2, day ? _white : const Color(0xFF8C8FA8), line: 2.5);
  c.shape(Path()..moveTo(64, 100)..lineTo(90, 78)..lineTo(116, 100)..close(), day ? _red : const Color(0xFF6E3B3B), line: 2.5);
  c.rrect(const Rect.fromLTRB(82, 106, 98, 120), 2, day ? _lightBlue : _yellow, line: 2);
  c.canvas.restore();
  c.canvas.drawRRect(frame, Paint()..color = _ink..style = PaintingStyle.stroke..strokeWidth = 3);
}

/// A wicker basket, heaped with apples or empty.
void _basket(_Pen c, {required bool full, double t = 0}) {
  c.groundShadow(100, 130);
  const wicker = Color(0xFFD9A15E);
  c.outline(Path()..moveTo(46, 94)..cubicTo(50, 18, 150, 18, 154, 94), width: 9);
  c.outline(Path()..moveTo(46, 94)..cubicTo(50, 18, 150, 18, 154, 94), width: 5, color: wicker);
  c.shape(_ellipse(100, 94, 120, 22), const Color(0xFF7A5232));
  if (full) {
    // A tap makes the heap jiggle: so many it barely fits.
    for (final (i, p) in const [Offset(56, 88), Offset(82, 86), Offset(108, 87), Offset(134, 86), Offset(70, 66), Offset(96, 64), Offset(122, 66), Offset(96, 44)].indexed) {
      final local = (t * 1.4 - (7 - i) * .05).clamp(0.0, 1.0);
      _apple(c, p - Offset(0, 10 * math.sin(math.pi * (local >= 1 ? 0 : local))), 14);
    }
  }
  final body = Path()
    ..moveTo(40, 94)
    ..quadraticBezierTo(100, 110, 160, 94)
    ..lineTo(146, _ground)
    ..lineTo(54, _ground)
    ..close();
  c.shape(body, wicker);
  for (final y in [112.0, 128.0]) {
    c.outline(Path()..moveTo(46, y)..quadraticBezierTo(100, y + 12, 154, y), width: 2, color: const Color(0xFFB07A3E));
  }
  for (var x = 62.0; x < 146; x += 14) {
    c.canvas.drawLine(Offset(x, 104), Offset(x + (100 - x) * .1, _ground - 2), Paint()..color = const Color(0xFFB07A3E)..strokeWidth = 2);
  }
}

/// The ginger cat curled up asleep, with its Zzz.
void _catAsleep(_Pen c, double t) {
  const ginger = Color(0xFFF2A65A);
  c.groundShadow(104, 140);
  c.shape(_ellipse(112, 124, 120, 56), ginger);
  c.outline(Path()..moveTo(168, 132)..quadraticBezierTo(150, 156, 90, 148), width: 11);
  c.outline(Path()..moveTo(168, 132)..quadraticBezierTo(150, 156, 90, 148), width: 7, color: ginger);
  for (final x in [44.0, 72.0]) {
    c.shape(Path()..moveTo(x - 8, 110)..lineTo(x, 88)..lineTo(x + 10, 106)..close(), ginger);
  }
  c.circle(const Offset(58, 120), 26, ginger);
  for (final x in [48.0, 68.0]) {
    c.outline(Path()..moveTo(x - 6, 118)..quadraticBezierTo(x, 124, x + 6, 118), width: 2.5);
  }
  c.shape(Path()..moveTo(55, 127)..lineTo(61, 127)..lineTo(58, 131)..close(), _pink, line: 1.5);
  // A tap sends the Zzz floating up and away; new ones come back.
  final lift = t >= 1 ? 0.0 : t;
  for (final (x, y, s) in const [(92.0, 82.0, 10.0), (110.0, 60.0, 14.0), (134.0, 32.0, 18.0)]) {
    final fade = (1 - lift * 1.4).clamp(0.0, 1.0);
    final dx = x + 18 * lift, dy = y - 40 * lift;
    c.outline(Path()..moveTo(dx, dy)..lineTo(dx + s, dy)..lineTo(dx, dy + s)..lineTo(dx + s, dy + s),
        width: 3, color: _blue.withValues(alpha: lift == 0 ? 1 : fade + (lift > .7 ? (lift - .7) * 3 : 0)));
  }
}

/// One big apple, whole or with a bite out of its side.
void _bigApple(_Pen c, {required bool bitten}) {
  const at = Offset(100, 90);
  const r = 50.0;
  c.groundShadow(100, 100);
  c.outline(Path()..moveTo(at.dx, at.dy - r * .8)..quadraticBezierTo(at.dx + 3, at.dy - r * 1.3, at.dx + 8, at.dy - r * 1.45), width: 5);
  c.shape(_ellipse(at.dx + 22, at.dy - 58, 32, 16), _green, line: 2.5);
  var apple = Path()
    ..moveTo(at.dx, at.dy - r * .75)
    ..cubicTo(at.dx + r * 1.3, at.dy - r * 1.3, at.dx + r * 1.3, at.dy + r, at.dx, at.dy + r)
    ..cubicTo(at.dx - r * 1.3, at.dy + r, at.dx - r * 1.3, at.dy - r * 1.3, at.dx, at.dy - r * .75)
    ..close();
  if (bitten) {
    // A big bite out of the right side: the notch is gone, and a band of
    // pale flesh runs along its edge.
    List<Rect> bites(double grow) => [
          for (final (x, y) in const [(142.0, 66.0), (148.0, 92.0), (142.0, 118.0)])
            Rect.fromCircle(center: Offset(x, y), radius: 19 + grow),
        ];
    final bite = _blob(bites(0));
    final rest = Path.combine(PathOperation.difference, apple, bite);
    final flesh = Path.combine(PathOperation.difference, Path.combine(PathOperation.intersect, apple, _blob(bites(9))), bite);
    c.shape(rest, _red, line: 0);
    c.fill(flesh, const Color(0xFFFFF3D6));
    for (final p in const [Offset(116, 84), Offset(118, 100)]) {
      c.shape(_ellipse(p.dx, p.dy, 6, 9), _brown, line: 1);
    }
    c.fill(_ellipse(at.dx - 22, at.dy - 14, 14, 24), const Color(0x66FFFFFF));
    c.outline(rest);
    return;
  }
  c.shape(apple, _red);
  c.fill(_ellipse(at.dx - 22, at.dy - 14, 14, 24), const Color(0x66FFFFFF));
}
