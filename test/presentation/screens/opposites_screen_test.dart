import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yandee/audio/opposites_voice.dart';
import 'package:yandee/domain/opposites/opposites.dart';
import 'package:yandee/presentation/screens/opposites_screen.dart';

import '../../support/fake_opposites_voice.dart';
import '../../support/screen_sizes.dart';

void main() {
  Future<FakeOppositesVoice> pumpGame(WidgetTester tester, {String startAt = 'speed'}) async {
    final voice = FakeOppositesVoice();
    final game = OppositesGame();
    while (game.pair.id != startAt) {
      game.next();
    }
    await tester.pumpWidget(MaterialApp(home: OppositesScreen(voiceFactory: () => voice, gameFactory: () => game)));
    await tester.pump();
    return voice;
  }

  Finder stage(String pairId) => find.byKey(ValueKey('opposites_pair_$pairId'));

  Future<void> tapStage(WidgetTester tester, String pairId, {int times = 1, Duration wait = const Duration(milliseconds: 600)}) async {
    for (var i = 0; i < times; i++) {
      await tester.tap(stage(pairId));
      // The first frame only starts a ticker; the second one moves it on.
      await tester.pump();
      await tester.pump(wait);
    }
  }

  testWidgets('starts with the car and the snail, each saying its word', (tester) async {
    final voice = await pumpGame(tester);
    expect(find.text('Быстрый'), findsOneWidget);
    expect(find.text('Медленный'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('opposites_car')));
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.byKey(const ValueKey('opposites_snail')));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(voice.said, ['Быстрый!', 'Медленный!']);
  });

  testWidgets('the train grows long wagon by wagon, drives off and comes back short', (tester) async {
    final voice = await pumpGame(tester, startAt: 'length');
    await tapStage(tester, 'length', times: 2);
    expect(voice.sounds.where((s) => s == OppositeSound.pop), hasLength(2));
    expect(voice.said, ['Длинный!']);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(voice.said, ['Длинный!', 'Короткий!']);
  });

  testWidgets('the bush grows into a tall tree and back', (tester) async {
    final voice = await pumpGame(tester, startAt: 'height');
    await tapStage(tester, 'height', times: 4);
    expect(voice.said, ['Высокий!']);
    await tapStage(tester, 'height');
    expect(voice.said, ['Высокий!', 'Низкий!']);
  });

  testWidgets('apples fill the basket, then it tips out empty', (tester) async {
    final voice = await pumpGame(tester, startAt: 'basket');
    await tapStage(tester, 'basket', times: 5);
    expect(voice.said, ['Полная!']);
    await tapStage(tester, 'basket', wait: const Duration(seconds: 2));
    expect(voice.said, ['Полная!', 'Пустая!']);
  });

  testWidgets('bites out of the apple, then a whole new one', (tester) async {
    final voice = await pumpGame(tester, startAt: 'apple');
    await tapStage(tester, 'apple', times: 3);
    expect(voice.sounds.where((s) => s == OppositeSound.chomp), hasLength(3));
    await tapStage(tester, 'apple');
    expect(voice.said, ['Надкусанное!', 'Целое!']);
  });

  testWidgets('the puppy hides in its kennel and jumps out barking', (tester) async {
    final voice = await pumpGame(tester, startAt: 'kennel');
    await tapStage(tester, 'kennel');
    await tapStage(tester, 'kennel');
    expect(voice.said, ['Внутри!', 'Снаружи!']);
    expect(voice.sounds, contains(OppositeSound.bark));
  });

  testWidgets('the cat wakes with a meow and goes back to sleep when left alone', (tester) async {
    final voice = await pumpGame(tester, startAt: 'sleep');
    await tapStage(tester, 'sleep');
    expect(voice.said, ['Мяу! Проснулся!']);
    await tester.pump(const Duration(seconds: 6));
    expect(voice.said.last, 'Спит!');
  });

  testWidgets('day turns to night and back', (tester) async {
    final voice = await pumpGame(tester, startAt: 'time');
    await tapStage(tester, 'time', times: 2, wait: const Duration(seconds: 1));
    expect(voice.said, ['Ночь!', 'День!']);
  });

  testWidgets('the balloon blows up big and bursts into a small new one', (tester) async {
    final voice = await pumpGame(tester, startAt: 'balloon');
    await tapStage(tester, 'balloon', times: 4);
    expect(voice.said, ['Большой!']);
    await tapStage(tester, 'balloon');
    expect(voice.said, ['Большой!', 'Маленький!']);
  });

  testWidgets('the arrow pulses once both words are heard, and brings the next pair', (tester) async {
    final voice = await pumpGame(tester, startAt: 'time');
    Finder pulse() => find.ancestor(
        of: find.byKey(const ValueKey('opposites_next_button')), matching: find.byType(ScaleTransition));
    expect(pulse(), findsNothing);
    await tapStage(tester, 'time', times: 2, wait: const Duration(seconds: 1));
    expect(pulse(), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('opposites_next_button')));
    await tester.pump(const Duration(seconds: 1));
    expect(stage('balloon'), findsOneWidget);
    expect(voice.sounds.last, OppositeSound.pop);
  });

  testWidgets('the back button leaves and releases the sound', (tester) async {
    final voice = FakeOppositesVoice();
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => OppositesScreen(voiceFactory: () => voice)),
          ),
          child: const Text('открыть'),
        ),
      ),
    ));
    await tester.tap(find.text('открыть'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('opposites_back_button')));
    await tester.pumpAndSettle();
    expect(find.text('открыть'), findsOneWidget);
    expect(voice.disposeCalled, isTrue);
  });

  for (final size in [phoneScreen, ...tabletWindowSizes]) {
    testWidgets('every pair lays out in a ${describeSize(size)} window', (tester) async {
      useScreenSize(tester, size);
      await pumpGame(tester);
      for (var i = 0; i < 9; i++) {
        await tester.tap(find.byKey(const ValueKey('opposites_next_button')));
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull);
      }
    });
  }
}
