import 'package:flutter/animation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yandee/domain/models/object_outline.dart';
import 'package:yandee/domain/models/object_rect.dart';
import 'package:yandee/domain/models/scene_object.dart';
import 'package:yandee/domain/modes/tap_reaction.dart';
import 'package:yandee/presentation/widgets/object_reaction_geometry.dart';

void main() {
  const size = Size(400, 600);

  /// The poses of [reaction], one per millisecond from start to end.
  List<PiecePose> run(TapReaction reaction) => [
        for (var ms = 0; ms <= reactionDuration(reaction).inMilliseconds; ms++)
          piecePoseAt(reaction, Duration(milliseconds: ms)),
      ];

  group('the piece', () {
    test('follows the outline when the object has one', () {
      const fox = SceneObject(
        id: 'fox',
        label: 'Лиса',
        audio: 'fox.wav',
        rect: ObjectRect(x: 0, y: 0, width: 1, height: 1),
        outline: ObjectOutline([(x: 0.5, y: 0.5), (x: 0.75, y: 0.5), (x: 0.5, y: 1)]),
      );
      final path = reactionPiecePath(fox, size);
      expect(path.getBounds(), const Rect.fromLTRB(200, 300, 300, 600));
      expect(path.contains(const Offset(210, 320)), isTrue);
      expect(path.contains(const Offset(290, 590)), isFalse); // outside the triangle
    });

    test('is the rounded tap zone too when the outline is too short to enclose anything', () {
      for (final points in [
        <({double x, double y})>[],
        [(x: 0.3, y: 0.4)],
        [(x: 0.3, y: 0.4), (x: 0.6, y: 0.8)],
      ]) {
        final ball = SceneObject(
          id: 'ball',
          label: 'Мяч',
          audio: 'ball.wav',
          rect: const ObjectRect(x: 0.25, y: 0.5, width: 0.5, height: 0.25),
          outline: ObjectOutline(points),
        );
        final path = reactionPiecePath(ball, size);
        expect(path.getBounds(), const Rect.fromLTRB(100, 300, 300, 450), reason: '${points.length} points');
        expect(path.contains(const Offset(200, 375)), isTrue);
      }
    });

    test('is the tap zone with rounded corners when there is no outline', () {
      const ball = SceneObject(
        id: 'ball',
        label: 'Мяч',
        audio: 'ball.wav',
        rect: ObjectRect(x: 0.25, y: 0.5, width: 0.5, height: 0.25),
      );
      final path = reactionPiecePath(ball, size);
      expect(path.getBounds(), const Rect.fromLTRB(100, 300, 300, 450));
      expect(path.contains(const Offset(200, 375)), isTrue);
      expect(path.contains(const Offset(101, 301)), isFalse); // the corner is cut
    });
  });

  group('jump', () {
    test('starts and ends at rest', () {
      expect(piecePoseAt(TapReaction.jump, Duration.zero), (scale: 1.0, shift: 0.0));
      expect(piecePoseAt(TapReaction.jump, jumpDuration), (scale: 1.0, shift: 0.0));
      expect(piecePoseAt(TapReaction.jump, jumpDuration * 3), (scale: 1.0, shift: 0.0));
    });

    test('grows to 1.14, dips to 0.97, never moves sideways', () {
      final poses = run(TapReaction.jump);
      final scales = poses.map((pose) => pose.scale);
      expect(scales.reduce((a, b) => a > b ? a : b), closeTo(1.14, 0.005));
      expect(scales.reduce((a, b) => a < b ? a : b), closeTo(0.97, 0.005));
      expect(poses.every((pose) => pose.shift == 0), isTrue);
    });

    test('the top of the hop comes before the dip', () {
      final scales = run(TapReaction.jump).map((pose) => pose.scale).toList();
      final top = scales.indexOf(scales.reduce((a, b) => a > b ? a : b));
      final dip = scales.indexOf(scales.reduce((a, b) => a < b ? a : b));
      expect(top, lessThan(dip));
    });
  });

  group('correct', () {
    test('lasts as long as the stars, and hops exactly like a jump', () {
      expect(reactionDuration(TapReaction.correct), starsDuration);
      for (final ms in [0, 60, 150, 300, 480]) {
        final at = Duration(milliseconds: ms);
        expect(piecePoseAt(TapReaction.correct, at), piecePoseAt(TapReaction.jump, at));
      }
      expect(piecePoseAt(TapReaction.correct, const Duration(milliseconds: 700)), (scale: 1.0, shift: 0.0));
    });
  });

  group('wrong', () {
    test('starts and ends at rest', () {
      expect(piecePoseAt(TapReaction.wrong, Duration.zero), (scale: 1.0, shift: 0.0));
      expect(piecePoseAt(TapReaction.wrong, wrongDuration), (scale: 1.0, shift: 0.0));
    });

    test('lifts to 1.08 and wobbles left then right, dying down', () {
      final poses = run(TapReaction.wrong);
      final scales = poses.map((pose) => pose.scale);
      final shifts = poses.map((pose) => pose.shift).toList();
      expect(scales.reduce((a, b) => a > b ? a : b), closeTo(1.08, 0.0005));
      expect(scales.every((scale) => scale >= 1), isTrue);
      final left = shifts.reduce((a, b) => a < b ? a : b);
      final right = shifts.reduce((a, b) => a > b ? a : b);
      expect(left, closeTo(-0.014, 0.0005));
      expect(right, closeTo(0.012, 0.0005));
      expect(shifts.indexOf(left), lessThan(shifts.indexOf(right)));
    });

    test('swings left, right, left, right by 1.4, 1.2, 0.8 and 0.5 % of the width, each smaller than the last', () {
      // The wobble is spread over eight equal stretches of an ease-out run;
      // the swings are reached at its third to sixth stop. Find when the run
      // gets there (the ease-out curve is itself only approximated, hence
      // the tolerance).
      Duration whenRunReaches(double share) {
        var low = 0, high = wrongDuration.inMicroseconds;
        while (high - low > 1) {
          final mid = (low + high) ~/ 2;
          if (Curves.easeOut.transform(mid / wrongDuration.inMicroseconds) < share) {
            low = mid;
          } else {
            high = mid;
          }
        }
        return Duration(microseconds: high);
      }

      final swings = [
        for (var stop = 2; stop <= 5; stop++) piecePoseAt(TapReaction.wrong, whenRunReaches(stop / 7)).shift,
      ];
      expect(swings[0], closeTo(-0.014, 2.5e-4));
      expect(swings[1], closeTo(0.012, 2.5e-4));
      expect(swings[2], closeTo(-0.008, 2.5e-4));
      expect(swings[3], closeTo(0.005, 2.5e-4));
      for (var i = 1; i < swings.length; i++) {
        expect(swings[i].abs(), lessThan(swings[i - 1].abs()));
      }
    });
  });

  group('stars', () {
    const bounds = Rect.fromLTWH(100, 200, 80, 120);

    test('start at the piece\'s centre, small and solid', () {
      for (var i = 0; i < starCount; i++) {
        final pose = starPoseAt(i, Duration.zero, pieceBounds: bounds, pictureWidth: 400);
        expect(pose.center, bounds.center);
        expect(pose.scale, closeTo(0.3, 1e-9));
        expect(pose.opacity, 1);
      }
    });

    test('end out past the piece, faded away, each in its own direction', () {
      final ends = [
        for (var i = 0; i < starCount; i++) starPoseAt(i, starsDuration, pieceBounds: bounds, pictureWidth: 400),
      ];
      for (final pose in ends) {
        expect(pose.opacity, 0);
        // Half the piece's longer side, plus 6.8 % and 2.9 % of the picture.
        expect((pose.center - bounds.center).distance, closeTo(60 + 400 * 0.068 + 400 * 0.029, 1e-6));
      }
      expect(ends.map((pose) => pose.center).toSet(), hasLength(starCount));
    });

    test('a star is 6.8 % of the picture wide', () {
      expect(starSize(400), closeTo(27.2, 1e-9));
    });
  });
}
