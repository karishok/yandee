import 'dart:async';

import '../models/scene_object.dart';
import 'scene_mode.dart';
import 'scene_mode_effects.dart';
import 'tap_reaction.dart';

/// «Скажи сам» — Explore with a pause for the child's own word. A trial,
/// switched on by a parent (see `SayItSetting`), for testing with a few
/// children before it becomes anything more.
///
/// The child taps a thing and hears its name, as in Explore. Then the game
/// waits: for [pause] the thing gently hops now and then and a speech
/// bubble shows — it's the child's turn to say the word. Nothing listens:
/// no microphone, nothing is judged; the parent next to them is the one
/// who hears it. When the pause is over the name is said once more, so a
/// child who didn't say it hears it again, and one who did hears it
/// confirmed.
///
/// Touches during the name and the pause get a hop and no sound: a
/// toddler tapping on would otherwise fill the very silence this is for.
class SayItMode implements SceneMode {
  SayItMode({
    required this.effects,
    required this.onCueChanged,
    this.pause = defaultPause,
    Future<void> Function(Duration) wait = _delay,
  }) : _wait = wait;

  /// How long the game waits for the child's word. Speech therapists'
  /// "expectant pause" is a few seconds; shorter, and a toddler hasn't
  /// started yet.
  static const Duration defaultPause = Duration(seconds: 4);

  /// How often the waiting thing hops during the pause.
  static const Duration hopEvery = Duration(milliseconds: 1300);

  static Future<void> _delay(Duration d) => Future<void>.delayed(d);

  final SceneModeEffects effects;

  /// Told whenever [cue] changes, so the screen shows or hides the bubble.
  final void Function() onCueChanged;
  final Duration pause;
  final Future<void> Function(Duration) _wait;

  SceneObject? _busyWith;
  SceneObject? _cue;
  bool _stopped = false;

  /// The thing whose word the child is invited to say right now, or null
  /// when nothing is waiting.
  SceneObject? get cue => _cue;

  @override
  void activate() {}

  /// Ends any pause in progress without a sound — the mode was switched
  /// away from, or the scene closed.
  void stop() {
    _stopped = true;
    _setCue(null);
  }

  @override
  void onObjectTapped(SceneObject object) {
    effects.reactToTap(object, TapReaction.jump);
    if (_busyWith != null || _stopped) return;
    _busyWith = object;
    unawaited(_turn(object));
  }

  Future<void> _turn(SceneObject object) async {
    await effects.announceObject(object);
    if (_stopped) return;
    _setCue(object);
    var waited = Duration.zero;
    while (waited < pause) {
      final step = pause - waited < hopEvery ? pause - waited : hopEvery;
      await _wait(step);
      waited += step;
      if (_stopped) return;
      if (waited < pause) effects.reactToTap(object, TapReaction.jump);
    }
    _setCue(null);
    await effects.announceObject(object);
    _busyWith = null;
  }

  void _setCue(SceneObject? object) {
    if (_cue == object) return;
    _cue = object;
    onCueChanged();
  }
}
