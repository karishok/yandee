import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:yandee/data/content_repository.dart';
import 'package:yandee/domain/play_timer.dart';
import 'package:yandee/platform/review_prompt.dart';
import 'package:yandee/presentation/screens/home_screen.dart';
import 'package:yandee/presentation/screens/parental_gate_screen.dart';
import 'package:yandee/presentation/screens/parents_screen.dart';
import 'package:yandee/presentation/widgets/play_timer_scope.dart';

import '../../support/memory_review_prompt_storage.dart';
import '../../support/parental_gate_helper.dart';
import '../../support/screen_sizes.dart';

ContentRepository _unusedRepository() => ContentRepository(
      httpClient: MockClient((_) async => throw const SocketException('offline')),
      baseUrl: Uri.parse('https://example.invalid/v1/'),
      cacheRootProvider: () async => throw StateError('the home screen reads no scenes'),
    );

Widget _opened(String what) => Scaffold(body: Text('$what открыто'));

Widget _home({ReviewPrompter? reviewPrompter}) => PlayTimerProvider(
      timer: PlayTimer(),
      child: MaterialApp(
        home: HomeScreen(
          contentRepository: _unusedRepository(),
          scenesScreenBuilder: (_) => _opened('сцены'),
          monstersScreenBuilder: (_) => _opened('монстрики'),
          shapesScreenBuilder: (_) => _opened('фигурки'),
          oppositesScreenBuilder: (_) => _opened('противоположности'),
          countingScreenBuilder: (_) => _opened('цифры'),
          lettersScreenBuilder: (_) => _opened('буквы'),
          reviewPrompter: reviewPrompter,
        ),
      ),
    );

const _cards = ['scenes_card', 'monsters_card', 'shapes_game_card', 'opposites_card', 'counting_card', 'letters_card'];

void main() {
  testWidgets('shows six games, two in a row on a phone', (tester) async {
    useScreenSize(tester, phoneScreen);
    await tester.pumpWidget(_home());
    await tester.pump();

    for (final title in ['Слова', 'Цвета', 'Фигуры', 'Противоположности', 'Цифры', 'Буквы']) {
      expect(find.text(title), findsOneWidget);
    }
    final tops = [for (final key in _cards) tester.getTopLeft(find.byKey(ValueKey(key)))];
    expect(tops[0].dy, tops[1].dy);
    expect(tops[2].dy, tops[3].dy);
    expect(tops[2].dy, greaterThan(tops[0].dy));
    expect(tops[4].dy, greaterThan(tops[2].dy));
    expect(tops[4].dy, tops[5].dy);
    expect(tops[0].dx, lessThan(tops[1].dx));
    // Big cards: together they fill most of the screen.
    expect(tester.getSize(find.byKey(const ValueKey('scenes_card'))).width, greaterThan(150));
    expect(tester.getBottomLeft(find.byKey(const ValueKey('letters_card'))).dy, greaterThan(phoneScreen.height * .8));
  });

  for (final (key, opened) in const [
    ('scenes_card', 'сцены'),
    ('monsters_card', 'монстрики'),
    ('shapes_game_card', 'фигурки'),
    ('opposites_card', 'противоположности'),
    ('counting_card', 'цифры'),
    ('letters_card', 'буквы'),
  ]) {
    testWidgets('the $key card opens its game', (tester) async {
      await tester.pumpWidget(_home());
      await tester.pump();
      await tester.tap(find.byKey(ValueKey(key)));
      await tester.pumpAndSettle();
      expect(find.text('$opened открыто'), findsOneWidget);
    });
  }

  for (final size in [phoneScreen, ipad11Screen, ...tabletWindowSizes]) {
    testWidgets('lays out in a ${describeSize(size)} window', (tester) async {
      useScreenSize(tester, size);
      await tester.pumpWidget(_home());
      await tester.pump();
      expect(tester.takeException(), isNull);
      for (final key in _cards) {
        final rect = tester.getRect(find.byKey(ValueKey(key)));
        expect(rect.bottom, lessThanOrEqualTo(size.height), reason: '$key fits on the screen');
      }
    });
  }

  testWidgets('the settings button asks for the parental gate before the parents menu', (tester) async {
    await tester.pumpWidget(_home());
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
    var requests = 0;
    final storage = MemoryReviewPromptStorage(const ReviewPromptState(playDays: 3));
    final prompter = ReviewPrompter(storage: storage, requestReview: () async {
      requests++;
      return true;
    });
    await tester.pumpWidget(_home(reviewPrompter: prompter));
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
    await tester.pumpWidget(_home());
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

    // Leaving the parents menu lands on the home screen, not on a leftover gate.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(ParentalGateScreen), findsNothing);
    expect(find.byKey(const ValueKey('settings_button')), findsOneWidget);
  });
}
