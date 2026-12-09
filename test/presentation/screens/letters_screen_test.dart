import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yandee/domain/letters/letters.dart';
import 'package:yandee/presentation/screens/letters_screen.dart';

import '../../support/fake_letters_voice.dart';
import '../../support/screen_sizes.dart';

void main() {
  Future<FakeLettersVoice> pumpGame(WidgetTester tester) async {
    final voice = FakeLettersVoice();
    await tester.pumpWidget(MaterialApp(home: LettersScreen(voiceFactory: () => voice, random: math.Random(1))));
    await tester.pump(const Duration(seconds: 1));
    return voice;
  }

  Finder pictures() => find.byWidgetPredicate(
      (w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('letters_word_'));

  testWidgets('starts silent on А; each tap sings and brings out one more picture', (tester) async {
    final voice = await pumpGame(tester);
    expect(voice.said, isEmpty);
    final a = letters.first;
    for (var i = 1; i <= a.words.length; i++) {
      await tester.tap(find.byKey(const ValueKey('letters_letter')));
      await tester.pump(const Duration(seconds: 2));
      expect(pictures(), findsNWidgets(i));
    }
    expect(voice.said.where((s) => s == 'letter:А'), hasLength(a.words.length));
    expect(voice.said.where((s) => s.startsWith('word:')).toSet(), {for (final w in a.words) 'word:${w.word}'});

    // All out: a tap sings again, nothing new comes out.
    await tester.tap(find.byKey(const ValueKey('letters_letter')));
    await tester.pump(const Duration(seconds: 2));
    expect(pictures(), findsNWidgets(a.words.length));
  });

  testWidgets('with all pictures out, the next letter comes by itself', (tester) async {
    await pumpGame(tester);
    for (var i = 0; i < letters.first.words.length; i++) {
      await tester.tap(find.byKey(const ValueKey('letters_letter')));
      await tester.pump(const Duration(seconds: 2));
    }
    await tester.pump(const Duration(seconds: 8));
    expect(pictures(), findsNothing);
    expect(find.bySemanticsLabel('Буква Б'), findsWidgets);
  });

  testWidgets('the strip picks any letter', (tester) async {
    final voice = await pumpGame(tester);
    await tester.tap(find.byKey(const ValueKey('letters_chip_b')));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byKey(const ValueKey('letters_letter')));
    await tester.pump(const Duration(seconds: 2));
    expect(voice.said.first, 'letter:Б');
  });

  testWidgets('Find: asks «Где» once, a wrong letter says «Попробуй ещё раз», not itself; the right one brings a picture', (tester) async {
    final voice = await pumpGame(tester);
    await tester.tap(find.text('Найти'));
    await tester.pump(const Duration(seconds: 2));
    expect(voice.said.take(2).first, 'where');
    final asked = voice.said[1].substring('letter:'.length);
    final choices = find.byWidgetPredicate(
        (w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('letters_choice_'));
    expect(choices, findsNWidgets(3));
    String charOf(Element e) =>
        letters[int.parse(((e.widget.key! as ValueKey<String>).value).split('_').last)].char;
    final wrong = choices.evaluate().firstWhere((e) => charOf(e) != asked);
    final right = choices.evaluate().firstWhere((e) => charOf(e) == asked);

    voice.said.clear();
    await tester.tap(find.byWidget(wrong.widget));
    await tester.pump(const Duration(seconds: 2));
    expect(voice.said, ['try_again', 'letter:$asked']);

    voice.said.clear();
    await tester.tap(find.byWidget(right.widget));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(voice.said.first, 'letter:$asked');
    expect(voice.said.any((s) => s.startsWith('word:')), isTrue);
    expect(find.byKey(const ValueKey('letters_prize_1')), findsOneWidget);

    // The next question comes by itself, without «Где».
    voice.said.clear();
    await tester.pump(const Duration(seconds: 4));
    expect(voice.said, hasLength(1));
    expect(voice.said.single, startsWith('letter:'));
  });

  for (final size in [phoneScreen, ...tabletWindowSizes]) {
    testWidgets('lays out in a ${describeSize(size)} window', (tester) async {
      useScreenSize(tester, size);
      await pumpGame(tester);
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byKey(const ValueKey('letters_letter')));
        await tester.pump(const Duration(seconds: 2));
      }
      expect(tester.takeException(), isNull);
      for (final element in pictures().evaluate()) {
        final rect = tester.getRect(find.byWidget(element.widget));
        expect(rect.top, greaterThanOrEqualTo(0));
        expect(rect.bottom, lessThanOrEqualTo(size.height));
      }
      await tester.tap(find.text('Найти'));
      await tester.pump(const Duration(seconds: 2));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('closing the screen releases the voice', (tester) async {
    final voice = await pumpGame(tester);
    await tester.pumpWidget(const SizedBox());
    expect(voice.disposeCalled, isTrue);
  });
}
