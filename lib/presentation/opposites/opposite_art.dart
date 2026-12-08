import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// The pictures of the "Противоположности" game, drawn in code (like the
/// pieces of «Фигурки») so they stay crisp at any size and cost no assets.
///
/// Every picture is drawn on the same 200 × 160 board, standing on the
/// same ground line, so the two halves of a pair are to the same scale:
/// the big ball really is bigger than the small one.
class OppositeArt extends StatelessWidget {
  const OppositeArt(this.sideId, {super.key});

  /// [OppositeSide.id]: `big`, `small`, `long`…
  final String sideId;

  static const board = Size(200, 160);

  /// The pictures this widget can draw.
  static const ids = {
    'big', 'small', 'hot', 'cold', 'wet', 'dry', 'clean', 'dirty', 'open', 'closed',
    'full', 'empty', 'loud', 'quiet', 'fast', 'slow', 'happy', 'sad', 'long', 'short',
    'tall', 'low', 'light', 'heavy', 'soft', 'hard', 'fat', 'thin', 'many', 'few',
  };

  @override
  Widget build(BuildContext context) =>
      AspectRatio(aspectRatio: board.width / board.height, child: CustomPaint(painter: _ArtPainter(sideId)));
}

const _ink = Color(0xFF4A3B30);
const _red = Color(0xFFE2553F);
const _blue = Color(0xFF3F8FD8);
const _yellow = Color(0xFFF6C447);
const _green = Color(0xFF5DAA4F);
const _orange = Color(0xFFF08A3A);
const _pink = Color(0xFFEF8FB0);
const _brown = Color(0xFFA8703F);
const _lightBrown = Color(0xFFE7B98A);
const _white = Color(0xFFFFFBF4);
const _grey = Color(0xFF9C9690);
const _lightBlue = Color(0xFF9FD6F0);
const _shadow = Color(0x22000000);

/// Where everything stands.
const _ground = 150.0;

class _ArtPainter extends CustomPainter {
  _ArtPainter(this.id);

  final String id;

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
        _ladybug(c);
      case 'hot':
        _mug(c);
      case 'cold':
        _snowman(c);
      case 'wet':
        _puppy(c, wet: true);
      case 'dry':
        _puppy(c, umbrella: true);
      case 'clean':
        _puppy(c, bubbles: true);
      case 'dirty':
        _puppy(c, mud: true);
      case 'open':
        _box(c, open: true);
      case 'closed':
        _box(c, open: false);
      case 'full':
        _glass(c, full: true);
      case 'empty':
        _glass(c, full: false);
      case 'loud':
        _drum(c);
      case 'quiet':
        _mouse(c);
      case 'fast':
        _car(c);
      case 'slow':
        _snail(c);
      case 'happy':
        _bear(c, happy: true);
      case 'sad':
        _bear(c, happy: false);
      case 'long':
        _train(c, 3);
      case 'short':
        _train(c, 1);
      case 'tall':
        _tree(c);
      case 'low':
        _bush(c);
      case 'light':
        _balloon(c);
      case 'heavy':
        _stone(c);
      case 'soft':
        _pillow(c);
      case 'hard':
        _cube(c);
      case 'fat':
        _cat(c, fat: true);
      case 'thin':
        _cat(c, fat: false);
      case 'many':
        _apples(c, many: true);
      case 'few':
        _apples(c, many: false);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ArtPainter oldDelegate) => oldDelegate.id != id;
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

void _mug(_Pen c) {
  c.groundShadow(92, 96);
  // Steam: three wavy curls above the cup.
  for (final x in [72.0, 92.0, 112.0]) {
    c.outline(
        Path()
          ..moveTo(x, 66)
          ..cubicTo(x - 10, 56, x + 10, 46, x, 36)
          ..cubicTo(x - 10, 26, x + 10, 18, x, 8),
        width: 4,
        color: const Color(0xFFB8B0A8));
  }
  // Handle.
  c.outline(Path()..addOval(Rect.fromLTWH(118, 92, 34, 36)), width: 9, color: _ink);
  c.outline(Path()..addOval(Rect.fromLTWH(118, 92, 34, 36)), width: 4, color: _red);
  final cup = Path()
    ..moveTo(46, 78)
    ..lineTo(138, 78)
    ..lineTo(132, _ground - 10)
    ..quadraticBezierTo(130, _ground, 120, _ground)
    ..lineTo(64, _ground)
    ..quadraticBezierTo(54, _ground, 52, _ground - 10)
    ..close();
  c.shape(cup, _red);
  c.shape(Path()..addOval(Rect.fromLTRB(46, 72, 138, 86)), const Color(0xFF8A4B2A)); // tea
  // Little hearts on the cup.
  c.dot(const Offset(80, 112), 6, _white);
  c.dot(const Offset(100, 118), 4, _white);
  c.highlight(const Offset(62, 108), 8, 26);
}

void _snowman(_Pen c) {
  c.groundShadow(100, 100);
  c.circle(const Offset(100, 116), 36, _white);
  c.circle(const Offset(100, 66), 25, _white);
  // Scarf.
  c.rrect(const Rect.fromLTWH(76, 84, 48, 10), 5, _blue);
  c.rrect(const Rect.fromLTWH(108, 88, 10, 24), 4, _blue);
  // Bucket hat.
  c.shape(
      Path()
        ..moveTo(84, 46)
        ..lineTo(88, 22)
        ..lineTo(112, 22)
        ..lineTo(116, 46)
        ..close(),
      _grey);
  c.dot(const Offset(91, 62), 3.2);
  c.dot(const Offset(109, 62), 3.2);
  c.shape(
      Path()
        ..moveTo(100, 68)
        ..lineTo(122, 73)
        ..lineTo(100, 75)
        ..close(),
      _orange,
      line: 2);
  for (final y in [108.0, 124.0]) {
    c.dot(Offset(100, y), 3.5);
  }
  // Snowflakes around.
  for (final p in const [Offset(36, 40), Offset(160, 30), Offset(168, 100), Offset(30, 110)]) {
    for (var a = 0; a < 3; a++) {
      final d = Offset.fromDirection(a * math.pi / 3, 8);
      c.canvas.drawLine(p - d, p + d, Paint()..color = _lightBlue..strokeWidth = 3..strokeCap = StrokeCap.round);
    }
  }
}

void _balloon(_Pen c) {
  c.outline(
      Path()
        ..moveTo(100, 102)
        ..cubicTo(92, 116, 110, 128, 98, 148),
      width: 2);
  final balloon = Path()
    ..moveTo(100, 102)
    ..cubicTo(62, 88, 62, 18, 100, 18)
    ..cubicTo(138, 18, 138, 88, 100, 102)
    ..close();
  c.shape(balloon, _yellow);
  c.shape(
      Path()
        ..moveTo(95, 107)
        ..lineTo(105, 107)
        ..lineTo(100, 100)
        ..close(),
      _yellow,
      line: 2);
  c.highlight(const Offset(86, 44), 12, 22);
}

void _stone(_Pen c) {
  c.groundShadow(100, 140);
  final stone = Path()
    ..moveTo(34, _ground)
    ..cubicTo(26, 118, 48, 74, 92, 70)
    ..cubicTo(130, 66, 166, 92, 170, 124)
    ..cubicTo(172, 140, 168, _ground, 160, _ground)
    ..close();
  c.shape(stone, const Color(0xFF8E8A86));
  c.fill(
      Path()
        ..moveTo(60, 100)
        ..cubicTo(70, 84, 96, 80, 112, 84)
        ..cubicTo(90, 90, 76, 96, 60, 100),
      const Color(0x55FFFFFF));
  c.outline(
      Path()
        ..moveTo(120, 112)
        ..lineTo(132, 122)
        ..lineTo(128, 136),
      width: 2.5,
      color: const Color(0xFF6D6965));
}

void _glass(_Pen c, {required bool full}) {
  c.groundShadow(100, 80);
  final glass = Path()
    ..moveTo(62, 40)
    ..lineTo(138, 40)
    ..lineTo(128, _ground)
    ..lineTo(72, _ground)
    ..close();
  c.fill(glass, const Color(0x33BFE6F7));
  if (full) {
    final juice = Path()
      ..moveTo(65.5, 52)
      ..lineTo(134.5, 52)
      ..lineTo(126, _ground - 2)
      ..lineTo(74, _ground - 2)
      ..close();
    c.fill(juice, _orange);
    c.canvas.drawLine(const Offset(65.5, 52), const Offset(134.5, 52),
        Paint()..color = const Color(0xFFFFB46B)..strokeWidth = 4);
    c.dot(const Offset(90, 90), 3, const Color(0x66FFFFFF));
    c.dot(const Offset(110, 112), 2.5, const Color(0x66FFFFFF));
    c.dot(const Offset(98, 128), 2, const Color(0x66FFFFFF));
  }
  c.fill(
      Path()
        ..moveTo(70, 48)
        ..lineTo(76, 48)
        ..lineTo(82, 138)
        ..lineTo(78, 138)
        ..close(),
      const Color(0x99FFFFFF));
  c.outline(glass);
}

void _bear(_Pen c, {required bool happy}) {
  const head = Offset(100, 88);
  for (final x in [-38.0, 38.0]) {
    c.circle(head + Offset(x, -40), 17, _brown);
    c.circle(head + Offset(x, -40), 9, _lightBrown, line: 0);
  }
  c.circle(head, 56, _brown);
  c.shape(Path()..addOval(Rect.fromCenter(center: head + const Offset(0, 22), width: 52, height: 40)), _lightBrown,
      line: 0);
  c.shape(Path()..addOval(Rect.fromCenter(center: head + const Offset(0, 10), width: 18, height: 12)), _ink, line: 0);
  if (happy) {
    for (final x in [-22.0, 22.0]) {
      c.dot(head + Offset(x, -12), 5);
      c.dot(head + Offset(x + 2, -14), 1.6, _white);
      c.dot(head + Offset(x * 1.5, 8), 7, const Color(0x55EF8FB0));
    }
    c.outline(
        Path()
          ..moveTo(head.dx - 14, head.dy + 24)
          ..quadraticBezierTo(head.dx, head.dy + 40, head.dx + 14, head.dy + 24),
        width: 3.5);
  } else {
    for (final x in [-22.0, 22.0]) {
      c.dot(head + Offset(x, -10), 5);
      // Brows lifted in the middle.
      c.outline(
          Path()
            ..moveTo(head.dx + x * 1.4, head.dy - 20)
            ..lineTo(head.dx + x * .5, head.dy - 27),
          width: 3);
    }
    c.outline(
        Path()
          ..moveTo(head.dx - 13, head.dy + 34)
          ..quadraticBezierTo(head.dx, head.dy + 22, head.dx + 13, head.dy + 34),
        width: 3.5);
    final tear = Path()
      ..moveTo(head.dx + 26, head.dy - 2)
      ..quadraticBezierTo(head.dx + 20, head.dy + 10, head.dx + 26, head.dy + 12)
      ..quadraticBezierTo(head.dx + 32, head.dy + 10, head.dx + 26, head.dy - 2)
      ..close();
    c.shape(tear, _lightBlue, line: 1.5);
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

void _box(_Pen c, {required bool open}) {
  c.groundShadow(100, 130);
  const body = Rect.fromLTRB(40, 86, 160, _ground);
  if (open) {
    // The lid thrown back, behind the box.
    c.shape(
        Path()
          ..moveTo(40, 86)
          ..lineTo(56, 34)
          ..lineTo(176, 34)
          ..lineTo(160, 86)
          ..close(),
        const Color(0xFFC98A52));
    // Toys peeking out.
    c.circle(const Offset(80, 78), 20, _blue);
    c.highlight(const Offset(73, 70), 9, 6);
    final star = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? 22.0 : 10.0;
      final a = -math.pi / 2 + i * math.pi / 5;
      final p = Offset(124 + math.cos(a) * r, 74 + math.sin(a) * r);
      i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
    }
    c.shape(star..close(), _yellow);
  }
  c.rrect(body, 4, _brown);
  c.rrect(const Rect.fromLTRB(40, 104, 160, 116), 0, const Color(0xFFC98A52), line: 2);
  if (!open) {
    c.rrect(const Rect.fromLTRB(34, 72, 166, 90), 5, const Color(0xFFC98A52));
    c.rrect(const Rect.fromLTRB(92, 82, 108, 98), 3, _yellow, line: 2);
  }
}

// ------------------------------------------------------- the newer pictures

const _elephantGrey = Color(0xFFA9B4C2);
const _fur = Color(0xFFF4E3C8);
const _mud = Color(0xFF7A5232);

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
void _ladybug(_Pen c) {
  final leaf = Path()
    ..moveTo(52, _ground - 4)
    ..quadraticBezierTo(100, 112, 150, _ground - 4)
    ..quadraticBezierTo(100, _ground + 10, 52, _ground - 4)
    ..close();
  c.shape(leaf, _green);
  c.outline(Path()..moveTo(58, _ground - 4)..lineTo(144, _ground - 4), width: 2, color: const Color(0xFF3F8A45));
  const center = Offset(100, 128);
  c.circle(center + const Offset(-15, 0), 8, _ink, line: 0);
  c.circle(center, 15, _red);
  c.canvas.drawLine(center + const Offset(0, -15), center + const Offset(0, 15), Paint()..color = _ink..strokeWidth = 2);
  for (final d in const [Offset(-7, -6), Offset(7, -5), Offset(-6, 7), Offset(8, 7)]) {
    c.dot(center + d, 3);
  }
  c.dot(center + const Offset(-18, -2), 1.6, _white);
}

/// The puppy of the wet/dry and clean/dirty pairs: the same dog each time.
void _puppy(_Pen c, {bool wet = false, bool umbrella = false, bool bubbles = false, bool mud = false}) {
  final fur = wet ? const Color(0xFFE2D6C4) : _fur;
  if (wet || umbrella) _rain(c, umbrella: umbrella);
  if (wet) {
    c.fill(_ellipse(100, _ground, 140, 16), const Color(0xFFBFE3F5));
  } else if (mud) {
    c.shape(_ellipse(100, _ground, 150, 18), _mud, line: 0);
  } else {
    c.groundShadow(100, 100);
  }
  // Tail.
  c.outline(Path()..moveTo(126, 134)..quadraticBezierTo(150, 128, 148, 102), width: 9, color: _ink);
  c.outline(Path()..moveTo(126, 134)..quadraticBezierTo(150, 128, 148, 102), width: 5, color: _brown);
  c.shape(_ellipse(100, 118, 66, 62), fur);
  for (final x in [90.0, 110.0]) {
    c.rrect(Rect.fromLTWH(x - 7, 118, 14, 32), 7, fur);
  }
  // Ears, hanging (flat to the head when wet).
  for (final side in [-1.0, 1.0]) {
    c.canvas.save();
    c.canvas.translate(100 + side * 27, 70);
    c.canvas.rotate(side * (wet ? .08 : .3));
    c.shape(_ellipse(0, 6, 18, 38), _brown);
    c.canvas.restore();
  }
  c.circle(const Offset(100, 68), 29, fur);
  c.fill(_ellipse(111, 61, 16, 14), const Color(0xFFD9A46A));
  c.shape(_ellipse(100, 81, 30, 20), const Color(0xFFFFF7EA), line: 0);
  c.shape(_ellipse(100, 75, 11, 7), _ink, line: 0);
  c.outline(Path()..moveTo(94, 84)..quadraticBezierTo(100, 89, 106, 84), width: 2.2);
  for (final x in [89.0, 111.0]) {
    if (wet) {
      // Eyes squeezed shut against the rain.
      c.outline(Path()..moveTo(x - 4, 63)..quadraticBezierTo(x, 66, x + 4, 63), width: 2.5);
    } else {
      c.dot(Offset(x, 63), 3.8);
      c.dot(Offset(x + 1.2, 61.8), 1.2, _white);
    }
  }
  if (!wet && !mud) c.fill(_ellipse(100, 92, 8, 9), _pink); // tongue out
  if (wet) {
    for (final d in const [Offset(62, 92), Offset(140, 86), Offset(70, 124), Offset(134, 122)]) {
      c.shape(_drop(d, 5), _lightBlue, line: 1.5);
    }
  }
  if (mud) {
    // Splats of mud: a few lumps run together, with drips.
    for (final (x, y, k) in const [
      (88.0, 112.0, 1.2), (116.0, 128.0, 1.0), (90.0, 146.0, .8), (112.0, 146.0, .8),
      (88.0, 54.0, .7), (122.0, 82.0, .6), (72.0, 100.0, .6),
    ]) {
      c.fill(
          _blob([
            Rect.fromCenter(center: Offset(x, y), width: 14 * k, height: 11 * k),
            Rect.fromCenter(center: Offset(x + 6 * k, y + 3 * k), width: 9 * k, height: 8 * k),
            Rect.fromCenter(center: Offset(x - 6 * k, y + 2 * k), width: 8 * k, height: 7 * k),
            Rect.fromCenter(center: Offset(x + 1, y + 8 * k), width: 4 * k, height: 10 * k),
          ]),
          _mud);
    }
    for (final d in const [Offset(46, 120), Offset(156, 130), Offset(150, 112), Offset(52, 102)]) {
      c.dot(d, 4, _mud);
    }
  }
  if (bubbles) {
    for (final (x, y, r) in const [(54.0, 70.0, 10.0), (148.0, 60.0, 12.0), (44.0, 112.0, 7.0), (158.0, 100.0, 8.0), (128.0, 28.0, 6.0)]) {
      c.circle(Offset(x, y), r, const Color(0x55BFE6F7), line: 2);
      c.dot(Offset(x - r * .35, y - r * .35), r * .25, _white);
    }
    for (final p in const [Offset(70, 36), Offset(160, 136), Offset(40, 144)]) {
      _sparkle(c, p, 8);
    }
  }
}

Path _drop(Offset at, double r) => Path()
  ..moveTo(at.dx, at.dy - r * 2)
  ..quadraticBezierTo(at.dx - r * 1.2, at.dy - r * .2, at.dx, at.dy + r)
  ..quadraticBezierTo(at.dx + r * 1.2, at.dy - r * .2, at.dx, at.dy - r * 2)
  ..close();

void _sparkle(_Pen c, Offset p, double r) {
  final star = Path()
    ..moveTo(p.dx, p.dy - r)
    ..quadraticBezierTo(p.dx, p.dy, p.dx + r, p.dy)
    ..quadraticBezierTo(p.dx, p.dy, p.dx, p.dy + r)
    ..quadraticBezierTo(p.dx, p.dy, p.dx - r, p.dy)
    ..quadraticBezierTo(p.dx, p.dy, p.dx, p.dy - r)
    ..close();
  c.fill(star, _yellow);
}

/// A rain cloud; under an umbrella, the rain misses the dog.
void _rain(_Pen c, {required bool umbrella}) {
  final cloud = Path()
    ..addOval(const Rect.fromLTWH(56, 2, 40, 28))
    ..addOval(const Rect.fromLTWH(80, -6, 44, 36))
    ..addOval(const Rect.fromLTWH(110, 4, 36, 26));
  c.fill(cloud, const Color(0xFFB9C3CE));
  final rain = Paint()
    ..color = _lightBlue
    ..strokeWidth = 3
    ..strokeCap = StrokeCap.round;
  for (var i = 0; i < 9; i++) {
    final x = 30.0 + i * 18;
    if (umbrella && x > 40 && x < 160) {
      // Drops bouncing off the top of the umbrella.
      continue;
    }
    for (final y in [38.0, 70.0, 102.0]) {
      final dy = y + (i.isEven ? 0 : 14);
      c.canvas.drawLine(Offset(x, dy), Offset(x - 3, dy + 10), rain);
    }
  }
  if (umbrella) {
    final canopy = Path()
      ..moveTo(42, 44)
      ..quadraticBezierTo(100, -14, 158, 44)
      ..quadraticBezierTo(148, 38, 138, 44)
      ..quadraticBezierTo(129, 38, 120, 44)
      ..quadraticBezierTo(110, 38, 100, 44)
      ..quadraticBezierTo(90, 38, 80, 44)
      ..quadraticBezierTo(71, 38, 62, 44)
      ..quadraticBezierTo(52, 38, 42, 44)
      ..close();
    c.canvas.drawLine(const Offset(100, 16), const Offset(100, 42), Paint()..color = _ink..strokeWidth = 3);
    c.shape(canopy, _red);
    c.outline(Path()..moveTo(100, 16)..lineTo(80, 44)..moveTo(100, 16)..lineTo(120, 44), width: 2);
  }
}

/// A drum being hit, with the bang drawn round it.
void _drum(_Pen c) {
  c.groundShadow(100, 110);
  // The bang: a jagged burst behind the drum.
  final burst = Path();
  for (var i = 0; i < 24; i++) {
    final r = i.isEven ? 78.0 : 58.0;
    final a = i * math.pi / 12;
    final p = Offset(100 + math.cos(a) * r * 1.15, 86 + math.sin(a) * r * .9);
    i == 0 ? burst.moveTo(p.dx, p.dy) : burst.lineTo(p.dx, p.dy);
  }
  c.shape(burst..close(), const Color(0xFFFFE08A), line: 2);
  final body = Path()
    ..moveTo(56, 92)
    ..lineTo(56, 136)
    ..quadraticBezierTo(100, 158, 144, 136)
    ..lineTo(144, 92)
    ..close();
  c.shape(body, _red);
  final zig = Path()..moveTo(56, 100);
  for (var i = 1; i <= 8; i++) {
    zig.lineTo(56 + i * 11, i.isEven ? 100 : 138 + (i - 4).abs() * -1.5);
  }
  c.outline(zig, width: 2.5, color: _yellow);
  c.shape(_ellipse(100, 92, 88, 24), _white);
  for (final (x0, y0, x1, y1) in const [(52.0, 30.0, 88.0, 86.0), (150.0, 34.0, 114.0, 86.0)]) {
    c.canvas.drawLine(Offset(x0, y0), Offset(x1, y1), Paint()..color = _ink..strokeWidth = 8..strokeCap = StrokeCap.round);
    c.canvas.drawLine(Offset(x0, y0), Offset(x1, y1), Paint()..color = _lightBrown..strokeWidth = 4.5..strokeCap = StrokeCap.round);
    c.circle(Offset(x1, y1 - 2), 6, _brown, line: 2);
  }
}

/// A mouse tiptoeing: the quietest thing there is.
void _mouse(_Pen c) {
  c.groundShadow(96, 90);
  c.outline(Path()..moveTo(140, 136)..cubicTo(176, 140, 178, 108, 160, 104), width: 3, color: const Color(0xFFD98FA8));
  final body = Path()
    ..moveTo(52, 132)
    ..cubicTo(56, 96, 96, 84, 124, 98)
    ..cubicTo(148, 110, 150, 140, 136, 142)
    ..lineTo(64, 142)
    ..quadraticBezierTo(50, 142, 52, 132)
    ..close();
  c.shape(body, _grey);
  for (final x in [74.0, 120.0]) {
    c.shape(_ellipse(x, 146, 16, 8), _pink, line: 2);
  }
  c.circle(const Offset(66, 88), 18, _grey);
  c.fill(_ellipse(66, 88, 22, 22), const Color(0xFFF2B8C6));
  c.circle(const Offset(62, 104), 0.01, _grey, line: 0);
  final head = Path()
    ..moveTo(86, 98)
    ..quadraticBezierTo(60, 92, 36, 114)
    ..quadraticBezierTo(60, 126, 86, 120)
    ..close();
  c.shape(head, _grey);
  c.dot(const Offset(36, 114), 4, _pink);
  c.dot(const Offset(58, 106), 3.2);
  for (final dy in [-4.0, 2.0]) {
    c.outline(Path()..moveTo(44, 114)..lineTo(28, 110 + dy * 2), width: 1.2);
  }
  // "Shh": three small soft dots of sound, fading.
  for (final (i, p) in const [Offset(30, 70), Offset(22, 58), Offset(16, 46)].indexed) {
    c.dot(p, 3.5 - i, const Color(0xFFB8B0A8));
  }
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

void _pillow(_Pen c) {
  c.groundShadow(100, 150);
  final pillow = Path()
    ..moveTo(28, 92)
    ..quadraticBezierTo(100, 76, 172, 92)
    ..quadraticBezierTo(184, 120, 172, 146)
    ..quadraticBezierTo(100, 158, 28, 146)
    ..quadraticBezierTo(16, 120, 28, 92)
    ..close();
  c.shape(pillow, const Color(0xFFF6C9D8));
  c.outline(Path()..moveTo(62, 110)..quadraticBezierTo(100, 130, 138, 110), width: 2, color: const Color(0xFFD98FA8));
  c.dot(const Offset(100, 122), 4, _white);
  for (final p in const [Offset(28, 92), Offset(172, 92), Offset(172, 146), Offset(28, 146)]) {
    c.dot(p, 4, const Color(0xFFD98FA8));
  }
}

/// A wooden block — knock on it, it's hard.
void _cube(_Pen c) {
  c.groundShadow(100, 120);
  const front = Rect.fromLTRB(52, 78, 124, _ground);
  final top = Path()
    ..moveTo(52, 78)
    ..lineTo(80, 56)
    ..lineTo(152, 56)
    ..lineTo(124, 78)
    ..close();
  final side = Path()
    ..moveTo(124, 78)
    ..lineTo(152, 56)
    ..lineTo(152, 128)
    ..lineTo(124, _ground)
    ..close();
  c.shape(Path()..addRect(front), _orange);
  c.shape(top, const Color(0xFFF6B77A));
  c.shape(side, const Color(0xFFC96E2A));
  c.shape(_ellipse(88, 114, 30, 30), _yellow, line: 2.5);
  // "Knock knock" marks.
  for (final (x, y) in const [(34.0, 66.0), (26.0, 84.0)]) {
    c.canvas.drawLine(Offset(x, y), Offset(x + 12, y + 4), Paint()..color = _ink..strokeWidth = 3..strokeCap = StrokeCap.round);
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

void _apples(_Pen c, {required bool many}) {
  c.shape(_ellipse(100, _ground - 4, 170, 22), _white);
  const r = 15.0;
  final spots = many
      ? const [
          Offset(46, 128), Offset(78, 130), Offset(110, 131), Offset(142, 129), Offset(166, 126),
          Offset(62, 102), Offset(94, 104), Offset(126, 103), Offset(152, 100),
          Offset(78, 76), Offset(110, 77), Offset(138, 74), Offset(96, 50), Offset(124, 50),
        ]
      : const [Offset(100, 128)];
  for (final p in spots) {
    _apple(c, p, r);
  }
}
