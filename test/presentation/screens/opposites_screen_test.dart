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
    // The voice names where the thing starts.
    await tester.pump(const Duration(seconds: 1));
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

  testWidgets('the short train gets long wagon by wagon, drives off and a short one comes back', (tester) async {
    final voice = await pumpGame(tester, startAt: 'length');
    expect(voice.said, ['Короткий!']);
    await tapStage(tester, 'length', times: 2);
    expect(voice.sounds.where((s) => s == OppositeSound.pop), hasLength(2));
    expect(voice.said, ['Короткий!', 'Длинный!']);
    await tapStage(tester, 'length', wait: const Duration(seconds: 3));
    expect(voice.said, ['Короткий!', 'Длинный!', 'Короткий!']);
    await tapStage(tester, 'length');
    expect(voice.sounds.where((s) => s == OppositeSound.pop), hasLength(3));
  });

  testWidgets('the low sapling grows into a tall tree and back', (tester) async {
    final voice = await pumpGame(tester, startAt: 'height');
    expect(voice.said, ['Низкий!']);
    await tapStage(tester, 'height', times: 3);
    expect(voice.said, ['Низкий!', 'Высокий!']);
    await tapStage(tester, 'height');
    expect(voice.said, ['Низкий!', 'Высокий!', 'Низкий!']);
  });

  testWidgets('the empty basket fills apple by apple, then tips out', (tester) async {
    final voice = await pumpGame(tester, startAt: 'basket');
    expect(voice.said, ['Пустая!']);
    await tapStage(tester, 'basket', times: 5);
    expect(voice.said, ['Пустая!']);
    await tapStage(tester, 'basket');
    expect(voice.said, ['Пустая!', 'Полная!']);
    await tapStage(tester, 'basket', wait: const Duration(seconds: 3));
    expect(voice.said, ['Пустая!', 'Полная!', 'Пустая!']);
  });

  testWidgets('ice cools the hot tea, then melts and it steams again', (tester) async {
    final voice = await pumpGame(tester, startAt: 'temperature');
    expect(voice.said, ['Горячий!']);
    await tapStage(tester, 'temperature', times: 2);
    expect(voice.said, ['Горячий!']);
    await tapStage(tester, 'temperature');
    expect(voice.said, ['Горячий!', 'Холодный!']);
    await tapStage(tester, 'temperature', wait: const Duration(seconds: 2));
    expect(voice.said, ['Горячий!', 'Холодный!', 'Горячий!']);
  });

  testWidgets('the puppy outside hides in its kennel and jumps out barking', (tester) async {
    final voice = await pumpGame(tester, startAt: 'kennel');
    expect(voice.said, ['Снаружи!']);
    await tapStage(tester, 'kennel', wait: const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1)); // the tail shows in the door
    expect(voice.said, ['Снаружи!', 'Внутри!']);
    await tapStage(tester, 'kennel', wait: const Duration(seconds: 2));
    expect(voice.said, ['Снаружи!', 'Внутри!', 'Снаружи!']);
    expect(voice.sounds, contains(OppositeSound.bark));
  });

  testWidgets('the sleeping cat wakes with a meow and goes back to sleep when left alone', (tester) async {
    final voice = await pumpGame(tester, startAt: 'sleep');
    expect(voice.said, ['Спит!']);
    await tapStage(tester, 'sleep');
    expect(voice.said, ['Спит!', 'Мяу! Проснулся!']);
    await tester.pump(const Duration(seconds: 6));
    expect(voice.said.last, 'Спит!');
  });

  testWidgets('day turns to night and back', (tester) async {
    final voice = await pumpGame(tester, startAt: 'time');
    await tapStage(tester, 'time', times: 2, wait: const Duration(seconds: 3));
    expect(voice.said, ['День!', 'Ночь!', 'День!']);
  });

  testWidgets('the small balloon blows up big and bursts into a small new one', (tester) async {
    final voice = await pumpGame(tester, startAt: 'balloon');
    expect(voice.said, ['Маленький!']);
    await tapStage(tester, 'balloon');
    expect(voice.said, ['Маленький!']);
    await tapStage(tester, 'balloon');
    expect(voice.said, ['Маленький!', 'Большой!']);
    await tapStage(tester, 'balloon');
    expect(voice.said, ['Маленький!', 'Большой!', 'Маленький!']);
  });

  testWidgets('the car and the snail start without a word', (tester) async {
    final voice = await pumpGame(tester);
    expect(voice.said, isEmpty);
  });

  testWidgets('the arrow pulses once both words are heard, and brings the next pair', (tester) async {
    final voice = await pumpGame(tester, startAt: 'time');
    Finder pulse() => find.ancestor(
        of: find.byKey(const ValueKey('opposites_next_button')), matching: find.byType(ScaleTransition));
    expect(pulse(), findsNothing);
    await tapStage(tester, 'time', wait: const Duration(seconds: 3));
    expect(pulse(), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('opposites_next_button')));
    await tester.pump(const Duration(seconds: 1));
    expect(stage('balloon'), findsOneWidget);
    expect(voice.sounds.last, OppositeSound.pop);
  });

  testWidgets('the left arrow brings back the pair before, wrapping round', (tester) async {
    final voice = await pumpGame(tester);
    await tester.tap(find.byKey(const ValueKey('opposites_previous_button')));
    await tester.pump(const Duration(seconds: 1));
    expect(stage(oppositePairs.last.id), findsOneWidget);
    expect(voice.sounds.last, OppositeSound.pop);
    await tester.tap(find.byKey(const ValueKey('opposites_next_button')));
    await tester.pump(const Duration(seconds: 1));
    expect(stage('speed'), findsOneWidget);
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
