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
    'big', 'small', 'long', 'short', 'hot', 'cold', 'tall', 'low', 'light', 'heavy',
    'full', 'empty', 'happy', 'sad', 'fast', 'slow', 'open', 'closed', 'thick', 'thin',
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
const _purple = Color(0xFF9A6CC9);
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
        _sittingBear(c, 1);
      case 'small':
        _sittingBear(c, .42);
      case 'long':
        _train(c, 3);
      case 'short':
        _train(c, 1);
      case 'hot':
        _mug(c);
      case 'cold':
        _snowman(c);
      case 'tall':
        _tower(c, 5);
      case 'low':
        _tower(c, 2);
      case 'light':
        _balloon(c);
      case 'heavy':
        _stone(c);
      case 'full':
        _glass(c, full: true);
      case 'empty':
        _glass(c, full: false);
      case 'happy':
        _bear(c, happy: true);
      case 'sad':
        _bear(c, happy: false);
      case 'fast':
        _car(c);
      case 'slow':
        _snail(c);
      case 'open':
        _box(c, open: true);
      case 'closed':
        _box(c, open: false);
      case 'thick':
        _pencil(c, 30);
      case 'thin':
        _pencil(c, 10);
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

/// A teddy bear sitting on the ground, [k] times its full size: the big
/// bear and the little one are the same bear, so only the size differs.
void _sittingBear(_Pen c, double k) {
  Offset at(double x, double y) => Offset(100 + x * k, _ground - y * k);
  Rect oval(double x, double y, double w, double h) => Rect.fromCenter(center: at(x, y), width: w * k, height: h * k);
  final line = 3 * math.sqrt(k).clamp(.7, 1.0);
  c.groundShadow(100, 130 * k);
  // Body and belly.
  c.shape(Path()..addOval(oval(0, 40, 92, 80)), _brown, line: line);
  c.shape(Path()..addOval(oval(0, 36, 52, 48)), _lightBrown, line: 0);
  // Arms.
  for (final side in [-1.0, 1.0]) {
    c.shape(Path()..addOval(oval(side * 44, 48, 24, 40)), _brown, line: line);
  }
  // Feet, soles to us.
  for (final side in [-1.0, 1.0]) {
    c.shape(Path()..addOval(oval(side * 28, 12, 36, 26)), _brown, line: line);
    c.shape(Path()..addOval(oval(side * 28, 12, 20, 14)), _lightBrown, line: 0);
  }
  // Head.
  for (final side in [-1.0, 1.0]) {
    c.shape(Path()..addOval(oval(side * 30, 128, 26, 26)), _brown, line: line);
    c.shape(Path()..addOval(oval(side * 30, 128, 13, 13)), _lightBrown, line: 0);
  }
  c.shape(Path()..addOval(oval(0, 102, 84, 70)), _brown, line: line);
  c.shape(Path()..addOval(oval(0, 90, 38, 28)), _lightBrown, line: 0);
  c.shape(Path()..addOval(oval(0, 96, 14, 9)), _ink, line: 0);
  for (final side in [-1.0, 1.0]) {
    c.dot(at(side * 17, 110), 4 * k + .8);
    c.dot(at(side * 17 + 1.5, 111.5), 1.4 * k + .3, _white);
  }
  c.outline(
      Path()
        ..moveTo(at(-8, 86).dx, at(-8, 86).dy)
        ..quadraticBezierTo(at(0, 80).dx, at(0, 80).dy, at(8, 86).dx, at(8, 86).dy),
      width: line * .9);
}

void _ball(_Pen c, double r) {
  final center = Offset(100, _ground - r);
  c.groundShadow(100, r * 1.6);
  final ball = Path()..addOval(Rect.fromCircle(center: center, radius: r));
  c.fill(ball, _red);
  c.canvas
    ..save()
    ..clipPath(ball);
  // Two curved stripes across the ball.
  for (final (dx, color) in [(-1.25, _yellow), (1.25, _blue)]) {
    c.canvas.drawOval(
        Rect.fromCenter(center: center + Offset(r * dx, 0), width: r * 2.2, height: r * 2.6),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * .28);
  }
  c.canvas.restore();
  c.highlight(center + Offset(-r * .4, -r * .45), r * .42, r * .26);
  c.outline(ball);
}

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

void _tower(_Pen c, int blocks) {
  const side = 26.0;
  const colors = [_red, _yellow, _blue, _green, _purple];
  c.groundShadow(100, 60);
  for (var i = 0; i < blocks; i++) {
    final rect = Rect.fromLTWH(100 - 24, _ground - (i + 1) * side, 48, side);
    c.rrect(rect, 4, colors[i % colors.length]);
    c.rrect(rect.deflate(7), 2, const Color(0x44FFFFFF), line: 0);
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

void _pencil(_Pen c, double thickness) {
  final y = 96.0;
  final top = y - thickness / 2, bottom = y + thickness / 2;
  const left = 30.0, right = 176.0;
  final tip = left + 14 + thickness * .7;
  // The line it drew, as thick as the pencil's lead.
  c.canvas.drawLine(Offset(22, _ground - 8), const Offset(178, _ground - 8),
      Paint()..color = _purple..strokeWidth = thickness * .45..strokeCap = StrokeCap.round);
  c.rrect(Rect.fromLTRB(right - 14, top, right, bottom), math.min(5, thickness / 3), _pink);
  c.rrect(Rect.fromLTRB(right - 22, top, right - 12, bottom), 0, _grey, line: 2);
  c.shape(Path()..addRect(Rect.fromLTRB(tip, top, right - 22, bottom)), _purple);
  c.shape(
      Path()
        ..moveTo(tip, top)
        ..lineTo(left, y)
        ..lineTo(tip, bottom)
        ..close(),
      const Color(0xFFF3D3A8),
      line: 2.5);
  final lead = (tip - left) * .38;
  c.shape(
      Path()
        ..moveTo(left + lead, y - thickness / 2 * .38)
        ..lineTo(left, y)
        ..lineTo(left + lead, y + thickness / 2 * .38)
        ..close(),
      _purple,
      line: 2);
}
