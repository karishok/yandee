import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import 'package:yandee/data/cached_scene.dart';
import 'package:yandee/domain/models/object_outline.dart';
import 'package:yandee/domain/models/object_rect.dart';
import 'package:yandee/domain/models/scene.dart';
import 'package:yandee/domain/models/scene_object.dart';
import 'package:yandee/domain/models/scene_variant.dart';
import 'package:yandee/presentation/controllers/scene_controller.dart';
import 'package:yandee/presentation/widgets/scene_illustration.dart';

import '../../support/fake_audio_sink.dart';
import '../../support/fixture_assets.dart';

void main() {
  // Container is 800x800; a 400x300 (4:3) image inside it renders at
  // 800x600, letterboxed with 100px top/bottom margins.
  const ball = SceneObject(
    id: 'ball',
    label: 'Мяч',
    audio: 'ball.wav',
    rect: ObjectRect(x: 0.25, y: 0.5, width: 0.1, height: 0.2),
  );

  const cat = SceneObject(
    id: 'cat',
    label: 'Кот',
    audio: 'cat.wav',
    rect: ObjectRect(x: 0.5, y: 0.5, width: 0.1, height: 0.2),
  );

  const back = SceneObject(
    id: 'back',
    label: 'Задний',
    audio: 'back.wav',
    rect: ObjectRect(x: 0.2, y: 0.4, width: 0.4, height: 0.4),
  );

  const front = SceneObject(
    id: 'front',
    label: 'Передний',
    audio: 'front.wav',
    rect: ObjectRect(x: 0.4, y: 0.4, width: 0.2, height: 0.2),
  );

  testWidgets('positions a tap zone at the object rect and dispatches taps', (tester) async {
    // `testWidgets` runs the whole test body inside a FakeAsync zone (that's
    // what makes pump()/pumpAndSettle() able to fast-forward animations).
    // Real dart:io operations — Directory.createTemp, File.writeAsBytes —
    // and FileImage's real native decode callback never complete inside
    // that zone; they need tester.runAsync() to step out to the real event
    // loop. Just as importantly, pumpWidget() itself must run *inside* the
    // same runAsync() as the setup, because the widget's initState captures
    // whatever zone is current when it calls ImageStream.addListener() —
    // if that capture happens in the fake zone (i.e. pumpWidget is called
    // outside runAsync), the completion callback is queued on FakeAsync's
    // deferred microtask queue and never flushed, no matter how long a
    // *subsequent* runAsync() waits in real time.
    late Directory tempDir;
    late CachedScene cachedScene;
    final audio = FakeAudioSink();

    // flutter_test's default window is 800x600 logical pixels, so the
    // SizedBox(800, 800) below would otherwise be clamped down to 800x600
    // by the tight constraints the test view imposes on MaterialApp's
    // home — coincidentally the same 4:3 ratio as the fixture image, which
    // would silently zero out the letterboxing this test exists to check.
    // Explicitly sizing the test surface makes the container really 800x800.
    await tester.binding.setSurfaceSize(const Size(800, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.runAsync(() async {
      tempDir = await Directory.systemTemp.createTemp('yandee_illustration_test_');
      await writeFixturePng(tempDir, 'background.png', width: 400, height: 300);

      cachedScene = CachedScene(
        scene: Scene(
          id: 'demo',
          version: 1,
          title: 'Демо',
          minAgeMonths: 12,
          background: 'background.png',
          objects: [ball],
        ),
        directoryPath: tempDir.path,
      );

      await tester.pumpWidget(MaterialApp(
        home: SizedBox(
          width: 800,
          height: 800,
          child: ChangeNotifierProvider(
            create: (_) => SceneController(cachedScene: cachedScene, audioSink: audio),
            child: SceneIllustration(cachedScene: cachedScene),
          ),
        ),
      ));

      // Poll with real delays + real pumps until the background image has
      // decoded and the widget has rebuilt with its tap zones.
      for (var i = 0; i < 20 && find.byType(CircularProgressIndicator).evaluate().isNotEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        await tester.pump();
      }
    });
    addTearDown(() => tempDir.delete(recursive: true));

    final zoneFinder = find.byKey(const ValueKey('object_zone_ball'));
    expect(zoneFinder, findsOneWidget);

    final topLeft = tester.getTopLeft(zoneFinder);
    final size = tester.getSize(zoneFinder);
    expect(topLeft.dx, moreOrLessEquals(0.25 * 800));
    expect(topLeft.dy, moreOrLessEquals(100 + 0.5 * 600));
    expect(size.width, moreOrLessEquals(0.1 * 800));
    expect(size.height, moreOrLessEquals(0.2 * 600));

    await tester.tapAt(tester.getCenter(zoneFinder));
    await tester.pump();
    expect(audio.playedFiles, [cachedScene.audioPathFor(ball)]);
  });

  testWidgets('shows an error state instead of spinning forever when the background fails to decode', (
    tester,
  ) async {
    late Directory tempDir;
    late CachedScene cachedScene;
    final audio = FakeAudioSink();

    // Same zone requirement as above: the corrupt-image decode failure
    // (like the successful-decode callback) only fires the listener when
    // the whole setup + pumpWidget() runs inside a single runAsync() block.
    await tester.runAsync(() async {
      tempDir = await Directory.systemTemp.createTemp('yandee_illustration_error_test_');
      // Deliberately invalid PNG bytes: this must be caught by
      // ImageStreamListener's onError (which SceneIllustration now
      // provides), not left to crash the test via FlutterError.reportError.
      await File(p.join(tempDir.path, 'background.png')).writeAsBytes([1, 2, 3]);

      cachedScene = CachedScene(
        scene: Scene(
          id: 'demo',
          version: 1,
          title: 'Демо',
          minAgeMonths: 12,
          background: 'background.png',
          objects: [ball],
        ),
        directoryPath: tempDir.path,
      );

      await tester.pumpWidget(MaterialApp(
        home: ChangeNotifierProvider(
          create: (_) => SceneController(cachedScene: cachedScene, audioSink: audio),
          child: SceneIllustration(cachedScene: cachedScene),
        ),
      ));

      for (var i = 0; i < 20 && find.byType(CircularProgressIndicator).evaluate().isNotEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        await tester.pump();
      }
    });
    addTearDown(() => tempDir.delete(recursive: true));

    expect(find.byIcon(Icons.broken_image), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets(
    "a finger sliding through several objects without lifting plays each one's audio in order",
    (tester) async {
      late Directory tempDir;
      late CachedScene cachedScene;
      final audio = FakeAudioSink();

      await tester.binding.setSurfaceSize(const Size(800, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.runAsync(() async {
        tempDir = await Directory.systemTemp.createTemp('yandee_illustration_slide_test_');
        await writeFixturePng(tempDir, 'background.png', width: 400, height: 300);

        cachedScene = CachedScene(
          scene: Scene(
            id: 'demo',
            version: 1,
            title: 'Демо',
            minAgeMonths: 12,
            background: 'background.png',
            objects: [ball, cat],
          ),
          directoryPath: tempDir.path,
        );

        await tester.pumpWidget(MaterialApp(
          home: SizedBox(
            width: 800,
            height: 800,
            child: ChangeNotifierProvider(
              create: (_) => SceneController(cachedScene: cachedScene, audioSink: audio),
              child: SceneIllustration(cachedScene: cachedScene),
            ),
          ),
        ));

        for (var i = 0; i < 20 && find.byType(CircularProgressIndicator).evaluate().isNotEmpty; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          await tester.pump();
        }
      });
      addTearDown(() => tempDir.delete(recursive: true));

      final gesture = await tester.createGesture();
      await gesture.down(const Offset(240, 460)); // inside ball
      await tester.pump();
      await gesture.moveTo(const Offset(340, 460)); // empty gap between the two
      await tester.pump();
      await gesture.moveTo(const Offset(440, 460)); // inside cat
      await tester.pump();
      await gesture.up();
      await tester.pump();

      expect(audio.playedFiles, [
        cachedScene.audioPathFor(ball),
        cachedScene.audioPathFor(cat),
      ]);
    },
  );

  testWidgets(
    'leaving an object and coming back to it plays its audio again, but moving within it does not repeat',
    (tester) async {
      late Directory tempDir;
      late CachedScene cachedScene;
      final audio = FakeAudioSink();

      await tester.binding.setSurfaceSize(const Size(800, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.runAsync(() async {
        tempDir = await Directory.systemTemp.createTemp('yandee_illustration_reentry_test_');
        await writeFixturePng(tempDir, 'background.png', width: 400, height: 300);

        cachedScene = CachedScene(
          scene: Scene(
            id: 'demo',
            version: 1,
            title: 'Демо',
            minAgeMonths: 12,
            background: 'background.png',
            objects: [ball],
          ),
          directoryPath: tempDir.path,
        );

        await tester.pumpWidget(MaterialApp(
          home: SizedBox(
            width: 800,
            height: 800,
            child: ChangeNotifierProvider(
              create: (_) => SceneController(cachedScene: cachedScene, audioSink: audio),
              child: SceneIllustration(cachedScene: cachedScene),
            ),
          ),
        ));

        for (var i = 0; i < 20 && find.byType(CircularProgressIndicator).evaluate().isNotEmpty; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          await tester.pump();
        }
      });
      addTearDown(() => tempDir.delete(recursive: true));

      final gesture = await tester.createGesture();
      await gesture.down(const Offset(240, 460)); // inside ball
      await tester.pump();
      await gesture.moveTo(const Offset(260, 460)); // still inside ball
      await tester.pump();
      expect(audio.playedFiles, [cachedScene.audioPathFor(ball)]); // only once so far

      await gesture.moveTo(const Offset(340, 460)); // outside, empty space
      await tester.pump();
      await gesture.moveTo(const Offset(240, 460)); // back inside ball
      await tester.pump();
      await gesture.up();
      await tester.pump();

      expect(audio.playedFiles, [
        cachedScene.audioPathFor(ball),
        cachedScene.audioPathFor(ball),
      ]);
    },
  );

  testWidgets(
    'two fingers touching different objects at the same time both play their audio',
    (tester) async {
      late Directory tempDir;
      late CachedScene cachedScene;
      final audio = FakeAudioSink();

      await tester.binding.setSurfaceSize(const Size(800, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.runAsync(() async {
        tempDir = await Directory.systemTemp.createTemp('yandee_illustration_multitouch_test_');
        await writeFixturePng(tempDir, 'background.png', width: 400, height: 300);

        cachedScene = CachedScene(
          scene: Scene(
            id: 'demo',
            version: 1,
            title: 'Демо',
            minAgeMonths: 12,
            background: 'background.png',
            objects: [ball, cat],
          ),
          directoryPath: tempDir.path,
        );

        await tester.pumpWidget(MaterialApp(
          home: SizedBox(
            width: 800,
            height: 800,
            child: ChangeNotifierProvider(
              create: (_) => SceneController(cachedScene: cachedScene, audioSink: audio),
              child: SceneIllustration(cachedScene: cachedScene),
            ),
          ),
        ));

        for (var i = 0; i < 20 && find.byType(CircularProgressIndicator).evaluate().isNotEmpty; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          await tester.pump();
        }
      });
      addTearDown(() => tempDir.delete(recursive: true));

      final leftHand = await tester.createGesture(pointer: 1);
      final rightHand = await tester.createGesture(pointer: 2);
      await leftHand.down(const Offset(240, 460)); // inside ball
      await tester.pump();
      await rightHand.down(const Offset(440, 460)); // inside cat, simultaneously
      await tester.pump();
      await leftHand.up();
      await rightHand.up();
      await tester.pump();

      expect(audio.playedFiles, [
        cachedScene.audioPathFor(ball),
        cachedScene.audioPathFor(cat),
      ]);
    },
  );

  testWidgets(
    'when two objects overlap, the later one in scene.objects wins on the overlap, and the earlier one still responds outside the overlap',
    (tester) async {
      late Directory tempDir;
      late CachedScene cachedScene;
      final audio = FakeAudioSink();

      await tester.binding.setSurfaceSize(const Size(800, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.runAsync(() async {
        tempDir = await Directory.systemTemp.createTemp('yandee_illustration_overlap_test_');
        await writeFixturePng(tempDir, 'background.png', width: 400, height: 300);

        cachedScene = CachedScene(
          scene: Scene(
            id: 'demo',
            version: 1,
            title: 'Демо',
            minAgeMonths: 12,
            background: 'background.png',
            objects: [back, front],
          ),
          directoryPath: tempDir.path,
        );

        await tester.pumpWidget(MaterialApp(
          home: SizedBox(
            width: 800,
            height: 800,
            child: ChangeNotifierProvider(
              create: (_) => SceneController(cachedScene: cachedScene, audioSink: audio),
              child: SceneIllustration(cachedScene: cachedScene),
            ),
          ),
        ));

        for (var i = 0; i < 20 && find.byType(CircularProgressIndicator).evaluate().isNotEmpty; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          await tester.pump();
        }
      });
      addTearDown(() => tempDir.delete(recursive: true));

      final gesture = await tester.createGesture();
      await gesture.down(const Offset(400, 400)); // inside both back and front's overlap
      await tester.pump();
      await gesture.up();
      await tester.pump();
      expect(audio.playedFiles, [cachedScene.audioPathFor(front)]); // front wins the overlap

      await gesture.down(const Offset(200, 500)); // inside back only, outside front
      await tester.pump();
      await gesture.up();
      await tester.pump();
      expect(audio.playedFiles, [
        cachedScene.audioPathFor(front),
        cachedScene.audioPathFor(back),
      ]);
    },
  );

  testWidgets('in the flashlight game scenery on top of a target does not shadow it', (tester) async {
    late Directory tempDir;
    late CachedScene cachedScene;
    late SceneController controller;
    final audio = FakeAudioSink();
    // `front` sits on top of `hidden` (later in the list wins a tap), and
    // only `hidden` is something to find.
    const hidden = SceneObject(
      id: 'hidden',
      label: 'Лиса',
      audio: 'fox.wav',
      rect: ObjectRect(x: 0.2, y: 0.4, width: 0.4, height: 0.4),
      outline: ObjectOutline([(x: 0.2, y: 0.4), (x: 0.6, y: 0.4), (x: 0.4, y: 0.8)]),
    );
    // Scenery well away from both.
    const far = SceneObject(
      id: 'far',
      label: 'Дерево',
      audio: 'tree.wav',
      rect: ObjectRect(x: 0.8, y: 0.1, width: 0.1, height: 0.1),
    );

    await tester.binding.setSurfaceSize(const Size(800, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.runAsync(() async {
      tempDir = await Directory.systemTemp.createTemp('yandee_illustration_flashlight_test_');
      await writeFixturePng(tempDir, 'background.png', width: 400, height: 300);
      cachedScene = CachedScene(
        scene: Scene(
          id: 'demo',
          version: 1,
          title: 'Демо',
          minAgeMonths: 12,
          background: 'background.png',
          objects: [hidden, front, far],
        ),
        directoryPath: tempDir.path,
      );
      controller = SceneController(cachedScene: cachedScene, audioSink: audio);
      await tester.pumpWidget(MaterialApp(
        home: SizedBox(
          width: 800,
          height: 800,
          child: ChangeNotifierProvider.value(
            value: controller,
            child: SceneIllustration(cachedScene: cachedScene),
          ),
        ),
      ));
      for (var i = 0; i < 20 && find.byType(CircularProgressIndicator).evaluate().isNotEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        await tester.pump();
      }
    });
    addTearDown(() => tempDir.delete(recursive: true));
    addTearDown(controller.dispose);

    // Explore: the object on top answers.
    await tester.tapAt(tester.getCenter(find.byKey(const ValueKey('object_zone_front'))));
    await tester.pump();
    expect(audio.playedFiles, [cachedScene.audioPathFor(front)]);

    controller.setMode(SceneModeType.flashlight);
    await tester.pump();
    audio.playedFiles.clear();

    // Scenery alone: silent, nothing found.
    await tester.tapAt(tester.getCenter(find.byKey(const ValueKey('object_zone_far'))));
    await tester.pump();
    expect(audio.playedFiles, isEmpty);
    expect(controller.flashlight!.foundCount, 0);

    // The same spot as before now reaches the target underneath, and that
    // being the only target, finishes the round.
    await tester.tapAt(tester.getCenter(find.byKey(const ValueKey('object_zone_front'))));
    await tester.pump();
    expect(controller.flashlight!.isFound(hidden), isTrue);
    expect(controller.flashlight!.isComplete, isTrue);

    // Let the darkness fade and the congratulations timer run out.
    await tester.pump(const Duration(seconds: 3));
  });

  group('a touch is answered on screen', () {
    // See the first test of this file for why the whole setup, pumpWidget
    // included, runs inside one runAsync().
    // A scene with a realistic picture, in which the vase stands somewhere
    // else, in another shape.
    const vaseOutline = ObjectOutline([(x: 0.25, y: 0.5), (x: 0.35, y: 0.5), (x: 0.35, y: 0.7), (x: 0.25, y: 0.7)]);
    const vaseRealisticOutline = ObjectOutline([(x: 0.6, y: 0.1), (x: 0.8, y: 0.1), (x: 0.8, y: 0.3), (x: 0.6, y: 0.3)]);
    const vase = SceneObject(
      id: 'vase',
      label: 'Ваза',
      audio: 'vase.wav',
      rect: ObjectRect(x: 0.25, y: 0.5, width: 0.1, height: 0.2),
      outline: vaseOutline,
    );
    const realistic = SceneVariant(
      background: 'realistic.png',
      rects: {'vase': ObjectRect(x: 0.6, y: 0.1, width: 0.2, height: 0.2)},
      outlines: {'vase': vaseRealisticOutline},
    );

    Future<({CachedScene cachedScene, FakeAudioSink audio})> pumpScene(
      WidgetTester tester, {
      List<SceneObject> objects = const [ball, cat],
      SceneVariant? realistic,
    }) async {
      late Directory tempDir;
      late CachedScene cachedScene;
      final audio = FakeAudioSink();
      await tester.runAsync(() async {
        tempDir = await Directory.systemTemp.createTemp('yandee_illustration_reaction_test_');
        await writeFixturePng(tempDir, 'background.png', width: 400, height: 300);
        if (realistic != null) await writeFixturePng(tempDir, 'realistic.png', width: 400, height: 300);
        cachedScene = CachedScene(
          scene: Scene(
            id: 'demo',
            version: 1,
            title: 'Демо',
            minAgeMonths: 12,
            background: 'background.png',
            objects: objects,
            realistic: realistic,
          ),
          directoryPath: tempDir.path,
        );
        await tester.pumpWidget(MaterialApp(
          home: ChangeNotifierProvider(
            create: (_) => SceneController(
              cachedScene: cachedScene,
              audioSink: audio,
              findModeShuffle: (list) => list,
            ),
            child: SceneIllustration(cachedScene: cachedScene),
          ),
        ));
        for (var i = 0; i < 20 && find.byType(CircularProgressIndicator).evaluate().isNotEmpty; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          await tester.pump();
        }
      });
      addTearDown(() => tempDir.delete(recursive: true));
      return (cachedScene: cachedScene, audio: audio);
    }

    // The widgets above subscribed to the controller inside runAsync(), so
    // what follows an animation's end (and the controller's own awaits after
    // a right answer) is queued on the real event loop, not on FakeAsync's.
    // Give it a turn there before looking at the screen again.
    Future<void> settle(WidgetTester tester) async {
      await tester.pumpAndSettle();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pumpAndSettle();
    }

    Finder zone(SceneObject object) => find.byKey(ValueKey('object_zone_${object.id}'));
    Finder piece(SceneObject object) => find.byKey(ValueKey('object_reaction_${object.id}'));
    SceneController controllerOf(WidgetTester tester) =>
        tester.element(find.byType(SceneIllustration)).read<SceneController>();

    // Where the piece of [object] is cut, in the picture's own pixels, and
    // which picture it is cut from.
    Rect pieceBounds(WidgetTester tester, SceneObject object) {
      final clip = tester.widget<ClipPath>(find.descendant(of: piece(object), matching: find.byType(ClipPath)));
      return clip.clipper!.getClip(Size.zero).getBounds();
    }

    ImageProvider pieceImage(WidgetTester tester, SceneObject object) =>
        tester.widget<Image>(find.descendant(of: piece(object), matching: find.byType(Image))).image;

    Rect shareOfPicture(WidgetTester tester, ObjectRect rect) {
      final size = tester.getSize(find.byType(AspectRatio));
      return Rect.fromLTWH(rect.x * size.width, rect.y * size.height, rect.width * size.width, rect.height * size.height);
    }

    testWidgets('a tapped object hops, and the picture still takes touches through the hop', (tester) async {
      final scene = await pumpScene(tester);

      await tester.tapAt(tester.getCenter(zone(ball)));
      await tester.pump();
      expect(piece(ball), findsOneWidget);

      await tester.tapAt(tester.getCenter(zone(cat)));
      await tester.pump();
      expect(piece(ball), findsOneWidget);
      expect(piece(cat), findsOneWidget);
      expect(scene.audio.playedFiles.first, scene.cachedScene.audioPathFor(ball));

      await settle(tester);
      expect(piece(ball), findsNothing);
      expect(piece(cat), findsNothing);
    });

    testWidgets('a tap on empty picture moves nothing', (tester) async {
      await pumpScene(tester);
      // The same kind of touch on an object does show its piece...
      await tester.tapAt(tester.getCenter(zone(ball)));
      await tester.pump();
      expect(piece(ball), findsOneWidget);
      await settle(tester);
      expect(piece(ball), findsNothing);

      // ...and on empty picture there is nothing to move.
      await tester.tapAt(tester.getTopLeft(find.byType(SceneIllustration)) + const Offset(20, 20));
      await tester.pump();
      expect(piece(ball), findsNothing);
      expect(piece(cat), findsNothing);
    });

    testWidgets('switching the game drops a hop that is still going', (tester) async {
      await pumpScene(tester);
      await tester.tapAt(tester.getCenter(zone(ball)));
      await tester.pump();
      expect(piece(ball), findsOneWidget);

      tester.element(find.byType(SceneIllustration)).read<SceneController>().setMode(SceneModeType.find);
      await tester.pump();
      expect(piece(ball), findsNothing);
      await settle(tester);
    });

    testWidgets('finding: the wrong object wobbles without stars, the right one hops among them', (tester) async {
      await pumpScene(tester);
      tester.element(find.byType(SceneIllustration)).read<SceneController>().setMode(SceneModeType.find);
      await tester.pump();

      await tester.tapAt(tester.getCenter(zone(cat))); // the ball is asked for
      await tester.pump();
      expect(piece(cat), findsOneWidget);
      expect(find.byIcon(Icons.star_rounded), findsNothing);

      await tester.tapAt(tester.getCenter(zone(ball)));
      await tester.pump();
      expect(piece(ball), findsOneWidget);
      expect(find.byIcon(Icons.star_rounded), findsNWidgets(7));
      await settle(tester);
    });

    testWidgets('on the realistic picture the piece is cut from it, along its outline', (tester) async {
      final scene = await pumpScene(tester, objects: [vase, cat], realistic: realistic);
      await tester.tapAt(tester.getCenter(zone(vase)));
      await tester.pump();
      expect((pieceImage(tester, vase) as FileImage).file.path, scene.cachedScene.backgroundPath);
      expect(pieceBounds(tester, vase), shareOfPicture(tester, const ObjectRect(x: 0.25, y: 0.5, width: 0.1, height: 0.2)));
      await settle(tester);

      controllerOf(tester).togglePicture();
      await tester.pump(const Duration(milliseconds: 50)); // the pictures are still cross-fading
      await tester.tapAt(tester.getCenter(zone(vase)));
      await tester.pump();
      expect(piece(vase), findsOneWidget);
      expect((pieceImage(tester, vase) as FileImage).file.path, scene.cachedScene.realisticBackgroundPath);
      expect(pieceBounds(tester, vase), shareOfPicture(tester, const ObjectRect(x: 0.6, y: 0.1, width: 0.2, height: 0.2)));
      await settle(tester);
      expect(piece(vase), findsNothing);
    });

    testWidgets('finding on the realistic picture: the tapped object celebrates, cut from that picture', (tester) async {
      final scene = await pumpScene(tester, objects: [vase, cat], realistic: realistic);
      controllerOf(tester)
        ..togglePicture()
        ..setMode(SceneModeType.find); // the vase is asked for
      await tester.pump();
      await tester.tapAt(tester.getCenter(zone(vase)));
      await tester.pump();
      expect(find.byIcon(Icons.star_rounded), findsNWidgets(7));
      expect((pieceImage(tester, vase) as FileImage).file.path, scene.cachedScene.realisticBackgroundPath);
      expect(pieceBounds(tester, vase), shareOfPicture(tester, const ObjectRect(x: 0.6, y: 0.1, width: 0.2, height: 0.2)));
      await settle(tester);
    });

    testWidgets('switching the picture drops a hop that is still going', (tester) async {
      await pumpScene(tester, objects: [vase, cat], realistic: realistic);
      await tester.tapAt(tester.getCenter(zone(vase)));
      await tester.pump();
      expect(piece(vase), findsOneWidget);

      controllerOf(tester).togglePicture();
      await tester.pump();
      expect(piece(vase), findsNothing);
      await settle(tester);
    });

    testWidgets('leaving the scene mid-hop raises nothing and leaves nothing running', (tester) async {
      await pumpScene(tester, objects: [vase, cat], realistic: realistic);
      controllerOf(tester).setMode(SceneModeType.find);
      await tester.pump();
      await tester.tapAt(tester.getCenter(zone(cat))); // wrong: wobbles
      controllerOf(tester).setMode(SceneModeType.explore); // (dropping what moves)
      await tester.pump();
      await tester.tapAt(tester.getCenter(zone(cat)));
      await tester.tapAt(tester.getCenter(zone(vase)));
      await tester.pump(const Duration(milliseconds: 100));
      expect(piece(cat), findsOneWidget);
      expect(piece(vase), findsOneWidget);

      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
      expect(tester.takeException(), isNull);
      await settle(tester);
      expect(tester.takeException(), isNull);
    });
  });
}
