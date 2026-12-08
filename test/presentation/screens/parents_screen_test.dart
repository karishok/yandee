import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'dart:io';

import 'package:yandee/domain/play_timer.dart';
import 'package:yandee/domain/say_it_setting.dart';
import 'package:yandee/platform/external_links.dart';
import 'package:yandee/platform/review_prompt.dart';
import 'package:yandee/presentation/screens/about_screen.dart';
import 'package:yandee/presentation/screens/guided_access_screen.dart';
import 'package:yandee/presentation/screens/parents_screen.dart';
import 'package:yandee/presentation/widgets/play_timer_scope.dart';
import '../../support/memory_review_prompt_storage.dart';
import '../../support/screen_sizes.dart';

class _Harness {
  final timer = PlayTimer();
  final opened = <Uri>[];
  var opens = true;
  final reviewStorage = MemoryReviewPromptStorage();
  late final reviewPrompter = ReviewPrompter(storage: reviewStorage, requestReview: () async => true);
  final sayItDir = Directory.systemTemp.createTempSync('say_it');
  late final sayIt = SayItSetting(directory: () async => sayItDir);

  Widget build({TargetPlatform platform = TargetPlatform.iOS, String? installer}) => PlayTimerProvider(
        timer: timer,
        child: MaterialApp(
          home: ParentsScreen(
            openLink: (uri) async {
              opened.add(uri);
              return opens;
            },
            readVersion: () async => '1.2.0 (5)',
            readInstaller: () async => installer,
            platform: platform,
            reviewPrompter: reviewPrompter,
            sayItSetting: sayIt,
          ),
        ),
      );
}

void main() {
  for (final size in tabletWindowSizes) {
    testWidgets('lays out in a ${describeSize(size)} window', (tester) async {
      useScreenSize(tester, size);
      await tester.pumpWidget(_Harness().build());
      expect(tester.takeException(), isNull);
      expect(find.text('Таймер игры'), findsOneWidget);
    });
  }

  testWidgets('has the timer, app lock, feedback, rating and about entries', (tester) async {
    await tester.pumpWidget(_Harness().build());
    expect(find.text('Для родителей'), findsOneWidget);
    expect(find.text('Таймер игры'), findsOneWidget);
    for (final key in [
      'settings_guided_access_tile',
      'parents_feedback_tile',
      'parents_rate_tile',
      'parents_about_tile'
    ]) {
      expect(find.byKey(ValueKey(key)), findsOneWidget, reason: key);
    }
  });

  testWidgets('choosing 15 minutes starts the timer and shows what is left; «Выкл» stops it', (tester) async {
    final h = _Harness();
    await tester.pumpWidget(h.build());
    expect(find.byKey(const ValueKey('play_timer_remaining')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('play_timer_15')));
    await tester.pump();
    expect(h.timer.isRunning, isTrue);
    expect(h.timer.limit, const Duration(minutes: 15));
    expect(find.text('Осталось 15 мин'), findsOneWidget);

    await tester.pump(const Duration(seconds: 61));
    expect(find.text('Осталось 14 мин'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('play_timer_0')));
    await tester.pump();
    expect(h.timer.isRunning, isFalse);
    expect(find.byKey(const ValueKey('play_timer_remaining')), findsNothing);
  });

  testWidgets('the app-lock entry still leads to the Guided Access instructions', (tester) async {
    await tester.pumpWidget(_Harness().build());
    await tester.tap(find.byKey(const ValueKey('settings_guided_access_tile')));
    await tester.pumpAndSettle();
    expect(find.byType(GuidedAccessScreen), findsOneWidget);
  });

  testWidgets('«Написать нам» writes a letter with the version in its subject', (tester) async {
    final h = _Harness();
    await tester.pumpWidget(h.build());
    await tester.tap(find.byKey(const ValueKey('parents_feedback_tile')));
    await tester.pumpAndSettle();
    expect(h.opened, [feedbackMailUri('1.2.0 (5)')]);
  });

  testWidgets('without a mail app the address is shown instead', (tester) async {
    final h = _Harness()..opens = false;
    await tester.pumpWidget(h.build());
    await tester.tap(find.byKey(const ValueKey('parents_feedback_tile')));
    await tester.pumpAndSettle();
    expect(find.text('Не удалось открыть почту. Напишите на $feedbackEmail'), findsOneWidget);
  });

  testWidgets('«Оценить» opens the store of the platform', (tester) async {
    final ios = _Harness();
    await tester.pumpWidget(ios.build());
    await tester.tap(find.byKey(const ValueKey('parents_rate_tile')));
    await tester.pumpAndSettle();
    expect(ios.opened, [appStoreReviewUri]);

    final android = _Harness();
    await tester.pumpWidget(android.build(platform: TargetPlatform.android));
    await tester.tap(find.byKey(const ValueKey('parents_rate_tile')));
    await tester.pumpAndSettle();
    expect(android.opened, [ruStoreUri]);

    final play = _Harness();
    await tester.pumpWidget(play.build(platform: TargetPlatform.android, installer: 'com.android.vending'));
    await tester.tap(find.byKey(const ValueKey('parents_rate_tile')));
    await tester.pumpAndSettle();
    expect(play.opened, [googlePlayUri]);
  });

  testWidgets('after opening the store page from the menu, the rating sheet is not asked for soon', (tester) async {
    final h = _Harness();
    await tester.pumpWidget(h.build());
    await tester.tap(find.byKey(const ValueKey('parents_rate_tile')));
    await tester.pumpAndSettle();
    expect(h.reviewStorage.state.lastAskedAt, isNotNull);

    final failed = _Harness()..opens = false;
    await tester.pumpWidget(failed.build());
    await tester.tap(find.byKey(const ValueKey('parents_rate_tile')));
    await tester.pumpAndSettle();
    expect(failed.reviewStorage.state.lastAskedAt, isNull);
  });

  testWidgets('«О приложении» opens the About screen', (tester) async {
    await tester.pumpWidget(_Harness().build());
    await tester.scrollUntilVisible(find.byKey(const ValueKey('parents_about_tile')), 100);
    await tester.tap(find.byKey(const ValueKey('parents_about_tile')));
    await tester.pumpAndSettle();
    expect(find.byType(AboutScreen), findsOneWidget);
  });

  testWidgets('on an iPad the menu is a 560 pt column, not the whole screen', (tester) async {
    useScreenSize(tester, ipad11Screen);
    await tester.pumpWidget(_Harness().build());
    expect(tester.getSize(find.byType(ListView)).width, 560);
  });

  testWidgets('the «Скажи сам» trial switch is off, and a tap turns it on', (tester) async {
    final harness = _Harness();
    useScreenSize(tester, tabletWindowSizes.first);
    await tester.pumpWidget(harness.build());
    final tile = find.byKey(const ValueKey('parents_say_it_switch'));
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(tile).value, isFalse);
    await tester.tap(tile);
    await tester.pump();
    expect(harness.sayIt.value, isTrue);
    expect(tester.widget<SwitchListTile>(tile).value, isTrue);
  });
}
