import '../models/scene_object.dart';

/// How an object answers a touch for the eye — the sound aside.
enum TapReaction {
  /// The plain answer: the object hops.
  jump,

  /// The right answer in a finding game: a hop, and stars.
  correct,

  /// Not the one asked for: a gentle sideways wobble.
  wrong,
}

/// One touch's answer: which object moves, and how.
typedef ObjectReaction = ({SceneObject object, TapReaction reaction});
