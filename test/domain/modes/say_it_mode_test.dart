import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:yandee/domain/models/object_rect.dart';
import 'package:yandee/domain/models/scene_object.dart';
import 'package:yandee/domain/modes/say_it_mode.dart';
import 'package:yandee/domain/modes/tap_reaction.dart';

import '../../support/fake_scene_mode_effects.dart';

void main() {
  const rect = ObjectRect(x: 0, y: 0, width: 0.1, height: 0.1);
  const tree = SceneObject(id: 'tree', label: 'Дерево', audio: 'tree.mp3', rect: rect);
  const cat = SceneObject(id: 'cat', label: 'Кошка', audio: 'cat.mp3', rect: rect);

  late FakeSceneModeEffects effects;
  late List<Completer<void>> waits;
  late int cueChanges;
  late SayItMode mode;

  setUp(() {
    effects = FakeSceneModeEffects();
    waits = [];
    cueChanges = 0;
    mode = SayItMode(
      effects: effects,
      onCueChanged: () => cueChanges++,
      pause: const Duration(seconds: 4),
      wait: (_) {
        final c = Completer<void>();
        waits.add(c);
        return c.future;
      },
    );
  });

  Future<void> passWait() async {
    waits.last.complete();
    await pumpEventQueue();
  }

  test('a tap: the name, a quiet pause with the cue, then the name again', () async {
    mode.onObjectTapped(tree);
    await pumpEventQueue();
    expect(effects.announceObjectCalls, [tree]);
    expect(mode.cue, tree);

    // 4 s in steps of 1.3 s: four waits, a hop after each but the last.
    for (var i = 0; i < 4; i++) {
      await passWait();
    }
    expect(effects.reactions.where((r) => r.object == tree).length, 1 + 3);
    expect(mode.cue, isNull);
    expect(effects.announceObjectCalls, [tree, tree]);
    expect(cueChanges, 2);
  });

  test('taps during the pause hop but say nothing and start nothing', () async {
    mode.onObjectTapped(tree);
    await pumpEventQueue();
    mode.onObjectTapped(cat);
    mode.onObjectTapped(cat);
    expect(
        effects.reactions.where((r) => r.object == cat).map((r) => r.reaction), [TapReaction.jump, TapReaction.jump]);
    expect(effects.announceObjectCalls, [tree]);
    expect(mode.cue, tree);
  });

  test('after the turn a new tap starts a new one', () async {
    mode.onObjectTapped(tree);
    await pumpEventQueue();
    for (var i = 0; i < 4; i++) {
      await passWait();
    }
    mode.onObjectTapped(cat);
    await pumpEventQueue();
    expect(effects.announceObjectCalls, [tree, tree, cat]);
    expect(mode.cue, cat);
  });

  test('stop() ends the pause silently', () async {
    mode.onObjectTapped(tree);
    await pumpEventQueue();
    mode.stop();
    expect(mode.cue, isNull);
    await passWait();
    expect(effects.announceObjectCalls, [tree]);
  });
}
