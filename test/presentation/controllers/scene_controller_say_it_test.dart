import 'package:flutter_test/flutter_test.dart';
import 'package:yandee/data/cached_scene.dart';
import 'package:yandee/domain/models/object_rect.dart';
import 'package:yandee/domain/models/scene.dart';
import 'package:yandee/domain/models/scene_object.dart';
import 'package:yandee/presentation/controllers/scene_controller.dart';

import '../../support/fake_audio_sink.dart';

void main() {
  const rect = ObjectRect(x: 0, y: 0, width: 0.1, height: 0.1);
  const ball = SceneObject(id: 'ball', label: 'Мяч', audio: 'ball.wav', rect: rect);
  final cachedScene = CachedScene(
    scene:
        Scene(id: 'demo', version: 1, title: 'Демо', minAgeMonths: 12, background: 'background.png', objects: [ball]),
    directoryPath: '/cache/demo',
  );

  test('with «Скажи сам» on, Explore is the say-it game: name, cue, name again; Find and back keep it', () async {
    final audio = FakeAudioSink();
    final controller = SceneController(
      cachedScene: cachedScene,
      audioSink: audio,
      sayItEnabled: true,
      sayItPause: const Duration(milliseconds: 20),
    );
    expect(controller.modeType, SceneModeType.sayIt);
    controller.onObjectTapped(ball);
    await pumpEventQueue();
    expect(controller.sayItCue, ball);
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(controller.sayItCue, isNull);
    expect(audio.playedFiles, [cachedScene.audioPathFor(ball), cachedScene.audioPathFor(ball)]);

    controller.setMode(SceneModeType.find);
    controller.setMode(SceneModeType.explore);
    expect(controller.modeType, SceneModeType.sayIt);
    controller.dispose();
  });

  test('with «Скажи сам» off, there is no say-it game', () {
    final controller = SceneController(cachedScene: cachedScene, audioSink: FakeAudioSink());
    controller.setMode(SceneModeType.sayIt);
    expect(controller.modeType, SceneModeType.explore);
    expect(controller.sayItCue, isNull);
  });
}
