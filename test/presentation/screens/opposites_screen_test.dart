import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yandee/presentation/screens/opposites_screen.dart';

import '../../support/fake_opposites_voice.dart';
import '../../support/screen_sizes.dart';

void main() {
  Future<FakeOppositesVoice> pumpGame(WidgetTester tester) async {
    final voice = FakeOppositesVoice();
    await tester.pumpWidget(MaterialApp(home: OppositesScreen(voiceFactory: () => voice)));
    await tester.pump();
    return voice;
  }

  testWidgets('shows the first pair with its words', (tester) async {
    await pumpGame(tester);
    expect(find.byKey(const ValueKey('opposites_side_big')), findsOneWidget);
    expect(find.byKey(const ValueKey('opposites_side_small')), findsOneWidget);
    expect(find.text('Большой'), findsOneWidget);
    expect(find.text('Маленький'), findsOneWidget);
  });

  testWidgets('a tap on a picture says its word, as often as it is tapped', (tester) async {
    final voice = await pumpGame(tester);
    await tester.tap(find.byKey(const ValueKey('opposites_side_small')));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const ValueKey('opposites_side_small')));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const ValueKey('opposites_side_big')));
    // Not pumpAndSettle: with both heard, the arrow pulses for ever.
    await tester.pump(const Duration(seconds: 3));
    expect(voice.said, ['Маленький!', 'Маленький!', 'Большой!']);
  });

  testWidgets('the arrow brings the next pair, with a pop', (tester) async {
    final voice = await pumpGame(tester);
    await tester.tap(find.byKey(const ValueKey('opposites_next_button')));
    await tester.pumpAndSettle();
    expect(voice.pops, 1);
    expect(find.byKey(const ValueKey('opposites_side_long')), findsOneWidget);
    expect(find.byKey(const ValueKey('opposites_side_big')), findsNothing);
  });

  testWidgets('the arrow pulses once both pictures have been heard', (tester) async {
    await pumpGame(tester);
    Finder pulse() => find.ancestor(
        of: find.byKey(const ValueKey('opposites_next_button')), matching: find.byType(ScaleTransition));
    expect(pulse(), findsNothing);
    await tester.tap(find.byKey(const ValueKey('opposites_side_big')));
    await tester.tap(find.byKey(const ValueKey('opposites_side_small')));
    await tester.pump(const Duration(seconds: 3));
    expect(pulse(), findsOneWidget);
  });

  testWidgets('a pair left untouched invites a tap with a hop, without a word', (tester) async {
    final voice = await pumpGame(tester);
    await tester.pump(const Duration(seconds: 7));
    await tester.pump(const Duration(milliseconds: 300));
    expect(voice.said, isEmpty);
    await tester.pump(const Duration(seconds: 3));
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
      for (var i = 0; i < 10; i++) {
        await tester.tap(find.byKey(const ValueKey('opposites_next_button')));
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
    });
  }
}
