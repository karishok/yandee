import 'dart:math' as math;

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';

import '../../domain/models/scene_object.dart';
import '../../domain/modes/tap_reaction.dart';

/// How long an object's hop lasts.
const Duration jumpDuration = Duration(milliseconds: 480);

/// How long the "not this one" wobble lasts.
const Duration wrongDuration = Duration(milliseconds: 560);

/// How long the stars of a right answer fly.
const Duration starsDuration = Duration(milliseconds: 800);

/// How many stars a right answer sends out.
const int starCount = 7;

/// How long a reaction is on screen.
Duration reactionDuration(TapReaction reaction) => switch (reaction) {
      TapReaction.jump => jumpDuration,
      TapReaction.correct => starsDuration, // the hop is over before the stars are
      TapReaction.wrong => wrongDuration,
    };

/// The piece of the picture that moves when [object] reacts, for a picture
/// drawn at [size]: its outline, or — for an object with no outline on the
/// picture being shown — its tap zone with the corners rounded off. So is
/// an outline of fewer than three points: it encloses nothing, and a touch
/// must always have something to show.
Path reactionPiecePath(SceneObject object, Size size) {
  final outline = object.outline;
  if (outline != null && outline.points.length >= 3) {
    return Path()
      ..addPolygon([for (final point in outline.points) Offset(point.x * size.width, point.y * size.height)], true);
  }
  final zone = Rect.fromLTWH(
    object.rect.x * size.width,
    object.rect.y * size.height,
    object.rect.width * size.width,
    object.rect.height * size.height,
  );
  return Path()..addRRect(RRect.fromRectAndRadius(zone, Radius.circular(zone.shortestSide * 0.2)));
}

/// Where a reacting piece is: how much bigger than life, and how far to
/// the side (as a share of the picture's width; negative is left).
typedef PiecePose = ({double scale, double shift});

const _jumpStops = [0.0, 0.35, 0.7, 1.0];
const _jumpScales = [1.0, 1.14, 0.97, 1.0];

// Eight stops, seven equal steps between them: up, left, right, left,
// right, centre, down.
const _wrongStops = [0.0, 1 / 7, 2 / 7, 3 / 7, 4 / 7, 5 / 7, 6 / 7, 1.0];
const _wrongScales = [1.0, 1.08, 1.08, 1.08, 1.08, 1.08, 1.08, 1.0];
const _wrongShifts = [0.0, 0.0, -0.014, 0.012, -0.008, 0.005, 0.0, 0.0];

/// The pose of a piece [elapsed] into its [reaction]; at rest once the
/// movement is over.
PiecePose piecePoseAt(TapReaction reaction, Duration elapsed) {
  switch (reaction) {
    case TapReaction.jump:
    case TapReaction.correct:
      final t = _run(elapsed, jumpDuration);
      return (scale: _along(_jumpStops, _jumpScales, t), shift: 0.0);
    case TapReaction.wrong:
      final t = _run(elapsed, wrongDuration);
      return (scale: _along(_wrongStops, _wrongScales, t), shift: _along(_wrongStops, _wrongShifts, t));
  }
}

/// Where one star of a right answer is: its centre, its size relative to
/// [starSize], and how solid it is.
typedef StarPose = ({Offset center, double scale, double opacity});

const _starStops = [0.0, 0.7, 1.0];

/// The pose of star [index] (of [starCount]) [elapsed] into a right
/// answer, around a piece with [pieceBounds] on a picture [pictureWidth]
/// wide. The stars leave the piece's centre in a ring, clear the piece,
/// then drift a little further as they fade.
StarPose starPoseAt(int index, Duration elapsed, {required Rect pieceBounds, required double pictureWidth}) {
  final t = _run(elapsed, starsDuration);
  final angle = index * 2 * math.pi / starCount + 0.4;
  final reach = pieceBounds.longestSide / 2 + pictureWidth * 0.068;
  final distance = _along(_starStops, [0.0, reach, reach + pictureWidth * 0.029], t);
  return (
    center: pieceBounds.center + Offset(math.cos(angle), math.sin(angle)) * distance,
    scale: _along(_starStops, const [0.3, 1.0, 0.7], t),
    opacity: _along(_starStops, const [1.0, 1.0, 0.0], t),
  );
}

/// A star's side at full size on a picture [pictureWidth] wide.
double starSize(double pictureWidth) => pictureWidth * 0.068;

// How far along a movement lasting [total] is at [elapsed], 0..1, slowing
// towards its end.
double _run(Duration elapsed, Duration total) =>
    Curves.easeOut.transform((elapsed.inMicroseconds / total.inMicroseconds).clamp(0.0, 1.0));

// The value at [t] of a line drawn through [values] at [stops].
double _along(List<double> stops, List<double> values, double t) {
  for (var i = 1; i < stops.length; i++) {
    if (t <= stops[i]) {
      // Weighted this way round, the ends of a stretch come out exact.
      final share = (t - stops[i - 1]) / (stops[i] - stops[i - 1]);
      return values[i - 1] * (1 - share) + values[i] * share;
    }
  }
  return values.last;
}
