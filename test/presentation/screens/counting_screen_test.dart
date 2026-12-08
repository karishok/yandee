import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yandee/audio/counting_voice.dart';
import 'package:yandee/domain/counting/counting.dart';
import 'package:yandee/presentation/screens/counting_screen.dart';

import '../../support/fake_counting_voice.dart';
import '../../support/screen_sizes.dart';

void main() {
  Future<(FakeCountingVoice, CountingGame)> pumpGame(WidgetTester tester, {int seed = 1}) async {
    final voice = FakeCountingVoice();
    final game = CountingGame(random: math.Random(seed));
    await tester.pumpWidget(MaterialApp(home: CountingScreen(voiceFactory: () => voice, gameFactory: () => game)));
    await tester.pump();
    return (voice, game);
  }

  Finder treats() => find.byWidgetPredicate(
      (w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('counting_treat_'));

  testWidgets('a round names how many, then each tap counts one', (tester) async {
    final (voice, game) = await pumpGame(tester);
    final n = game.count;
    final amount = CountingPhrases.amount(game.treat, n).text;
    await tester.pump(const Duration(milliseconds: 600));
    expect(voice.said, [amount]);
    expect(treats(), findsNWidgets(n));

    for (var i = 0; i < n; i++) {
      await tester.tap(treats().first);
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(voice.said.length, 1 + n);
    expect(voice.said.last, amount);
    expect(voice.sfx.where((s) => s == CountingSfx.boing), hasLength(n));
    expect(treats(), findsNothing);
  });

  testWidgets('after the last tap the number shows, the monster eats and the next comes by itself', (tester) async {
    final (voice, game) = await pumpGame(tester);
    final firstRound = game.round;
    final n = game.count;
    for (var i = 0; i < n; i++) {
      await tester.tap(treats().first);
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.text('$n'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    expect(voice.sfx, contains(CountingSfx.chomp));
    expect(game.round, firstRound + 1);
    expect(game.counted, 0);
    await tester.pump(const Duration(seconds: 1));
    expect(treats(), findsNWidgets(game.count));
    expect(voice.said.last, CountingPhrases.amount(game.treat, game.count).text);
  });

  testWidgets('a round left untouched says nothing more', (tester) async {
    final (voice, _) = await pumpGame(tester);
    await tester.pump(const Duration(seconds: 12));
    expect(voice.said, hasLength(1));
  });

  for (final size in [phoneScreen, ...tabletWindowSizes]) {
    testWidgets('lays out in a ${describeSize(size)} window', (tester) async {
      useScreenSize(tester, size);
      await pumpGame(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      for (final element in treats().evaluate()) {
        final rect = tester.getRect(find.byWidget(element.widget));
        expect(rect.top, greaterThanOrEqualTo(0));
        expect(rect.bottom, lessThanOrEqualTo(size.height));
      }
    });
  }

  testWidgets('closing the screen releases the voice', (tester) async {
    final (voice, _) = await pumpGame(tester);
    await tester.pumpWidget(const SizedBox());
    expect(voice.disposeCalled, isTrue);
  });
}
