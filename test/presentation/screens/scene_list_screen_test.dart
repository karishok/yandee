import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' show Response;
import 'package:http/testing.dart';
import 'package:path/path.dart' as p;
import 'package:yandee/data/content_repository.dart';
import 'package:yandee/presentation/screens/scene_list_screen.dart';
import 'package:yandee/platform/review_prompt.dart';
import 'package:yandee/domain/play_timer.dart';
import 'package:yandee/presentation/screens/parental_gate_screen.dart';
import 'package:yandee/presentation/screens/parents_screen.dart';
import 'package:yandee/presentation/widgets/play_timer_scope.dart';

import '../../support/fixture_assets.dart';
import '../../support/memory_review_prompt_storage.dart';
import '../../support/parental_gate_helper.dart';
import '../../support/screen_sizes.dart';

// The brief's `_seedScene` writes raw placeholder bytes ([1, 2, 3]) for
// thumb.png. SceneListScreen's card renders that file through a real
// Image.file (no errorBuilder), and flutter_test runs widget tests against
// the real Skia image codec — decoding invalid PNG bytes throws
// asynchronously and gets reported via FlutterError.reportError, which
// fails the test at teardown ("Multiple exceptions ... at least one was
// unexpected") even though every explicit expect() already passed. We use
// the same `writeFixturePng` helper Tasks 12/13 introduced for
// background.png so thumb.png is real, decodable PNG data instead.
Future<void> _seedScene(Directory cacheRoot, String id, String title) async {
  final dir = Directory(p.join(cacheRoot.path, ContentRepository.cacheSubdirName, id));
  await dir.create(recursive: true);
  await writeFixturePng(dir, 'thumb.png', width: 64, height: 64);
  await File(p.join(dir.path, 'scene.json')).writeAsString(jsonEncode({
    'id': id,
    'version': 1,
    'title': title,
    'minAgeMonths': 12,
    'background': 'background.png',
    'objects': <Map<String, dynamic>>[],
  }));
}

// `testWidgets` bodies run inside a FakeAsync zone. Real dart:io calls
// (Directory.createTemp, File.writeAsBytes/readAsString, directory
// listing) never complete inside that zone, so all real I/O setup plus
// pumpWidget() (whose initState chain kicks off ContentRepository's real
// loadCachedIndex() call) must run inside a single
// tester.runAsync() block — same pattern Tasks 12/13 established for
// FileImage decoding. We poll with real delays + real pumps until
// SceneListScreen's own loading spinner clears before leaving the real zone,
// so no dangling real Future/Timer survives past
// runAsync() and trips the test framework's pending-timer check.
Future<void> _pumpAndSettleReal(WidgetTester tester) async {
  for (var i = 0; i < 40 && find.byType(CircularProgressIndicator).evaluate().isNotEmpty; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await tester.pump();
  }
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await tester.pump();
  }
}

void main() {
  for (final size in tabletWindowSizes) {
    testWidgets('lays out in a ${describeSize(size)} window', (tester) async {
      useScreenSize(tester, size);
      late Directory cacheRoot;

      await tester.runAsync(() async {
        cacheRoot = await Directory.systemTemp.createTemp('yandee_list_test_');
        await _seedScene(cacheRoot, 'farm', 'Ферма');
        final repository = ContentRepository(
          httpClient: MockClient((_) async => throw const SocketException('offline')),
          baseUrl: Uri.parse('https://example.invalid/v1/'),
          cacheRootProvider: () async => cacheRoot,
        );

        await tester.pumpWidget(MaterialApp(home: SceneListScreen(contentRepository: repository)));
        await _pumpAndSettleReal(tester);
      });
      addTearDown(() => cacheRoot.delete(recursive: true));

      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Ферма'), findsOneWidget);
    });
  }

  testWidgets('shows cached scenes as cards', (tester) async {
    late Directory cacheRoot;

    await tester.runAsync(() async {
      cacheRoot = await Directory.systemTemp.createTemp('yandee_list_test_');
      await _seedScene(cacheRoot, 'city', 'Город');
      await _seedScene(cacheRoot, 'farm', 'Ферма');
      final repository = ContentRepository(
        httpClient: MockClient((_) async => throw const SocketException('offline')),
        baseUrl: Uri.parse('https://example.invalid/v1/'),
        cacheRootProvider: () async => cacheRoot,
      );

      await tester.pumpWidget(MaterialApp(home: SceneListScreen(contentRepository: repository)));
      await _pumpAndSettleReal(tester);
    });
    addTearDown(() => cacheRoot.delete(recursive: true));

    await tester.pump();

    expect(find.text('Город'), findsOneWidget);
    expect(find.text('Ферма'), findsOneWidget);
  });

  testWidgets('shows cached scenes without contacting remote content', (tester) async {
    late Directory cacheRoot;
    var requestCount = 0;

    await tester.runAsync(() async {
      cacheRoot = await Directory.systemTemp.createTemp('yandee_list_test_local_only_');
      await _seedScene(cacheRoot, 'city', 'Город');
      final repository = ContentRepository(
        httpClient: MockClient((request) async {
          requestCount++;
          return Response('', 404);
        }),
        baseUrl: Uri.parse('https://example.invalid/v1/'),
        cacheRootProvider: () async => cacheRoot,
      );

      await tester.pumpWidget(MaterialApp(home: SceneListScreen(contentRepository: repository)));
      await _pumpAndSettleReal(tester);
    });
    addTearDown(() => cacheRoot.delete(recursive: true));

    await tester.pump();

    expect(find.text('Город'), findsOneWidget);
    expect(requestCount, 0);
  });

  testWidgets('the settings button asks for the parental gate before the parents menu', (tester) async {
    late Directory cacheRoot;

    await tester.runAsync(() async {
      cacheRoot = await Directory.systemTemp.createTemp('yandee_list_test_settings_');
      await _seedScene(cacheRoot, 'city', 'Город');
      final repository = ContentRepository(
        httpClient: MockClient((_) async => throw const SocketException('offline')),
        baseUrl: Uri.parse('https://example.invalid/v1/'),
        cacheRootProvider: () async => cacheRoot,
      );

      await tester.pumpWidget(PlayTimerProvider(
        timer: PlayTimer(),
        child: MaterialApp(home: SceneListScreen(contentRepository: repository)),
      ));
      await _pumpAndSettleReal(tester);
    });
    addTearDown(() => cacheRoot.delete(recursive: true));

    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('settings_button')));
    await tester.pumpAndSettle();
    expect(find.byType(ParentalGateScreen), findsOneWidget);
    expect(find.byType(ParentsScreen), findsNothing);

    await tester.tap(find.byKey(const ValueKey('parental_gate_close')));
    await tester.pumpAndSettle();
    expect(find.byType(ParentsScreen), findsNothing);

    await tester.tap(find.byKey(const ValueKey('settings_button')));
    await tester.pumpAndSettle();
    await solveParentalGate(tester);
    expect(find.byType(ParentsScreen), findsOneWidget);
  });

  testWidgets('leaving the parents menu asks the store for its rating sheet, when the time has come', (tester) async {
    late Directory cacheRoot;
    var requests = 0;
    final storage = MemoryReviewPromptStorage(const ReviewPromptState(playDays: 3));
    final prompter = ReviewPrompter(storage: storage, requestReview: () async {
      requests++;
      return true;
    });

    await tester.runAsync(() async {
      cacheRoot = await Directory.systemTemp.createTemp('yandee_list_test_review_');
      await _seedScene(cacheRoot, 'city', 'Город');
      final repository = ContentRepository(
        httpClient: MockClient((_) async => throw const SocketException('offline')),
        baseUrl: Uri.parse('https://example.invalid/v1/'),
        cacheRootProvider: () async => cacheRoot,
      );

      await tester.pumpWidget(PlayTimerProvider(
        timer: PlayTimer(),
        child: MaterialApp(home: SceneListScreen(contentRepository: repository, reviewPrompter: prompter)),
      ));
      await _pumpAndSettleReal(tester);
    });
    addTearDown(() => cacheRoot.delete(recursive: true));
    await tester.pump();

    // Closing the gate without solving it never asks: the child may be holding the phone.
    await tester.tap(find.byKey(const ValueKey('settings_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('parental_gate_close')));
    await tester.pumpAndSettle();
    expect(requests, 0);

    await tester.tap(find.byKey(const ValueKey('settings_button')));
    await tester.pumpAndSettle();
    await solveParentalGate(tester);
    expect(requests, 0, reason: 'not while the parent is using the menu');

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(requests, 1);

    // The next visit to the menu does not ask again.
    await tester.tap(find.byKey(const ValueKey('settings_button')));
    await tester.pumpAndSettle();
    await solveParentalGate(tester);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(requests, 1);
  });

  testWidgets('a second tap on the settings button does not stack a second gate', (tester) async {
    late Directory cacheRoot;

    await tester.runAsync(() async {
      cacheRoot = await Directory.systemTemp.createTemp('yandee_list_test_double_');
      await _seedScene(cacheRoot, 'city', 'Город');
      final repository = ContentRepository(
        httpClient: MockClient((_) async => throw const SocketException('offline')),
        baseUrl: Uri.parse('https://example.invalid/v1/'),
        cacheRootProvider: () async => cacheRoot,
      );

      await tester.pumpWidget(PlayTimerProvider(
        timer: PlayTimer(),
        child: MaterialApp(home: SceneListScreen(contentRepository: repository)),
      ));
      await _pumpAndSettleReal(tester);
    });
    addTearDown(() => cacheRoot.delete(recursive: true));

    await tester.pump();

    // Two taps before the first frame of the gate's route has been drawn.
    final onPressed = tester.widget<IconButton>(find.byKey(const ValueKey('settings_button'))).onPressed!;
    onPressed();
    onPressed();
    await tester.pumpAndSettle();
    expect(find.byType(ParentalGateScreen), findsOneWidget);

    await solveParentalGate(tester);
    expect(find.byType(ParentalGateScreen), findsNothing);
    expect(find.byType(ParentsScreen), findsOneWidget);

    // Leaving the parents menu lands on the list, not on a leftover gate.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(ParentalGateScreen), findsNothing);
    expect(find.byKey(const ValueKey('settings_button')), findsOneWidget);
  });

  testWidgets('shows a retry screen when the cache is empty and offline', (tester) async {
    late Directory cacheRoot;

    await tester.runAsync(() async {
      cacheRoot = await Directory.systemTemp.createTemp('yandee_list_test_empty_');
      final repository = ContentRepository(
        httpClient: MockClient((_) async => throw const SocketException('offline')),
        baseUrl: Uri.parse('https://example.invalid/v1/'),
        cacheRootProvider: () async => cacheRoot,
      );

      await tester.pumpWidget(MaterialApp(home: SceneListScreen(contentRepository: repository)));
      await _pumpAndSettleReal(tester);
    });
    addTearDown(() => cacheRoot.delete(recursive: true));

    await tester.pump();

    expect(find.text('Нет подключения'), findsOneWidget);
    expect(find.text('Повторить'), findsOneWidget);
  });

  testWidgets('tapping a card navigates to SceneScreen', (tester) async {
    late Directory cacheRoot;

    await tester.runAsync(() async {
      cacheRoot = await Directory.systemTemp.createTemp('yandee_list_test_nav_');
      await _seedScene(cacheRoot, 'city', 'Город');
      // scene_list navigates by id; SceneScreen's own background load will
      // just spin (no background.png seeded) — enough to confirm navigation.
      final repository = ContentRepository(
        httpClient: MockClient((_) async => throw const SocketException('offline')),
        baseUrl: Uri.parse('https://example.invalid/v1/'),
        cacheRootProvider: () async => cacheRoot,
      );

      await tester.pumpWidget(MaterialApp(home: SceneListScreen(contentRepository: repository)));
      await _pumpAndSettleReal(tester);
    });
    addTearDown(() => cacheRoot.delete(recursive: true));

    await tester.pump();

    // From here on we deliberately stay OUTSIDE runAsync(): SceneScreen's
    // own loadScene() future (real dart:io, no background.png seeded) is
    // meant to still be pending so we catch it mid-load. Calling
    // pumpAndSettle() after the tap would hang forever, because
    // MaterialPageRoute's push lands on a screen showing an indeterminate
    // CircularProgressIndicator, which never lets pumpAndSettle's "no more
    // scheduled frames" condition become true (same root cause Task 12
    // diagnosed for image decode, here via the push transition instead). A
    // single bounded pump is enough to let the finite push transition
    // complete.
    // Two game cards come first, so the first scene sits in the second row.
    await tester.ensureVisible(find.byKey(const ValueKey('scene_card_city')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('scene_card_city')));
    // A bare pump() first lets Navigator actually insert the pushed route
    // (tap()'s Navigator.push happens synchronously, but without a frame in
    // between, the transition's AnimationController has no ticks yet and
    // the new route's ModalScope is still marked offstage) — only then does
    // advancing by the transition duration bring SceneScreen onstage.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(CircularProgressIndicator), findsOneWidget); // SceneScreen's own loading state
  });

  testWidgets('shows the "Монстрики" game as the first card of the grid, and it opens the game', (tester) async {
    // Written for the phone grid: two cards per row, the first scene below.
    useScreenSize(tester, phoneScreen);
    late Directory cacheRoot;

    await tester.runAsync(() async {
      cacheRoot = await Directory.systemTemp.createTemp('yandee_list_test_');
      await _seedScene(cacheRoot, 'city', 'Город');
      final repository = ContentRepository(
        httpClient: MockClient((_) async => throw const SocketException('offline')),
        baseUrl: Uri.parse('https://example.invalid/v1/'),
        cacheRootProvider: () async => cacheRoot,
      );

      await tester.pumpWidget(MaterialApp(
        home: SceneListScreen(
          contentRepository: repository,
          monstersScreenBuilder: (_) => const Scaffold(body: Text('игра открыта')),
        ),
      ));
      await _pumpAndSettleReal(tester);
    });
    addTearDown(() => cacheRoot.delete(recursive: true));
    await tester.pump();

    final card = find.byKey(const ValueKey('monsters_card'));
    expect(card, findsOneWidget);
    expect(find.descendant(of: card, matching: find.text('Монстрики')), findsOneWidget);
    // A card like any scene's: same size, first in the grid, in front of
    // the other game card (same row) and of the first scene.
    final firstScene = find.byKey(const ValueKey('scene_card_city'));
    final shapes = find.byKey(const ValueKey('shapes_game_card'));
    expect(tester.getSize(card), tester.getSize(firstScene));
    expect(tester.getTopLeft(card).dy, tester.getTopLeft(shapes).dy);
    expect(tester.getTopLeft(card).dx, lessThan(tester.getTopLeft(shapes).dx));
    expect(tester.getTopLeft(card).dy, lessThan(tester.getTopLeft(firstScene).dy));

    await tester.tap(card);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('игра открыта'), findsOneWidget);
  });

  testWidgets('shows the "Фигурки" game right after "Монстрики", and it opens the game', (tester) async {
    late Directory cacheRoot;

    await tester.runAsync(() async {
      cacheRoot = await Directory.systemTemp.createTemp('yandee_list_test_');
      await _seedScene(cacheRoot, 'city', 'Город');
      final repository = ContentRepository(
        httpClient: MockClient((_) async => throw const SocketException('offline')),
        baseUrl: Uri.parse('https://example.invalid/v1/'),
        cacheRootProvider: () async => cacheRoot,
      );

      await tester.pumpWidget(MaterialApp(
        home: SceneListScreen(
          contentRepository: repository,
          shapesScreenBuilder: (_) => const Scaffold(body: Text('фигурки открыты')),
        ),
      ));
      await _pumpAndSettleReal(tester);
    });
    addTearDown(() => cacheRoot.delete(recursive: true));
    await tester.pump();

    final cards = find.descendant(of: find.byType(GridView), matching: find.byType(GestureDetector));
    expect((tester.widget(cards.at(1)) as GestureDetector).key, const ValueKey('shapes_game_card'));
    expect(find.text('Фигурки'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('shapes_game_card')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('фигурки открыты'), findsOneWidget);
  });

  testWidgets('shows a placeholder instead of the default red error box for a corrupt thumbnail', (tester) async {
    late Directory cacheRoot;

    await tester.runAsync(() async {
      cacheRoot = await Directory.systemTemp.createTemp('yandee_list_test_corrupt_thumb_');
      final dir = Directory(p.join(cacheRoot.path, ContentRepository.cacheSubdirName, 'bad'));
      await dir.create(recursive: true);
      // Deliberately invalid PNG bytes: exercises Image.file's errorBuilder
      // instead of a successful decode.
      await File(p.join(dir.path, 'thumb.png')).writeAsBytes([1, 2, 3]);
      await File(p.join(dir.path, 'scene.json')).writeAsString(jsonEncode({
        'id': 'bad',
        'version': 1,
        'title': 'Плохая',
        'minAgeMonths': 12,
        'background': 'background.png',
        'objects': <Map<String, dynamic>>[],
      }));

      final repository = ContentRepository(
        httpClient: MockClient((_) async => throw const SocketException('offline')),
        baseUrl: Uri.parse('https://example.invalid/v1/'),
        cacheRootProvider: () async => cacheRoot,
      );

      await tester.pumpWidget(MaterialApp(home: SceneListScreen(contentRepository: repository)));
      await _pumpAndSettleReal(tester);
    });
    addTearDown(() => cacheRoot.delete(recursive: true));

    await tester.pump();

    expect(find.text('Плохая'), findsOneWidget);
    expect(find.byIcon(Icons.image_not_supported), findsOneWidget);
  });

  for (final (size, columns) in const [
    (phoneScreen, 2),
    (ipadMiniScreen, 3),
    (ipad11Screen, 4),
    (ipad13Screen, 4),
  ]) {
    testWidgets('lays the cards out in $columns columns on a ${describeSize(size)} screen', (tester) async {
      useScreenSize(tester, size);
      late Directory cacheRoot;

      await tester.runAsync(() async {
        cacheRoot = await Directory.systemTemp.createTemp('yandee_list_test_');
        for (var i = 0; i < 4; i++) {
          await _seedScene(cacheRoot, 'scene$i', 'Сцена $i');
        }
        final repository = ContentRepository(
          httpClient: MockClient((_) async => throw const SocketException('offline')),
          baseUrl: Uri.parse('https://example.invalid/v1/'),
          cacheRootProvider: () async => cacheRoot,
        );

        await tester.pumpWidget(MaterialApp(home: SceneListScreen(contentRepository: repository)));
        await _pumpAndSettleReal(tester);
      });
      addTearDown(() => cacheRoot.delete(recursive: true));

      await tester.pump();

      // Two games and four scenes: six cards, so the first row is full on
      // every size here.
      final cards = [
        find.byKey(const ValueKey('monsters_card')),
        find.byKey(const ValueKey('shapes_game_card')),
        for (var i = 0; i < 4; i++) find.byKey(ValueKey('scene_card_scene$i')),
      ];
      final firstRowTop = tester.getTopLeft(cards.first).dy;
      final inFirstRow = cards.where((card) => tester.getTopLeft(card).dy == firstRowTop).length;
      expect(inFirstRow, columns);
    });
  }
}
