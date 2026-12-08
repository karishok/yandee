import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yandee/platform/review_prompt.dart';

import '../support/memory_review_prompt_storage.dart';

void main() {
  group('ReviewPromptPolicy', () {
    final monday = DateTime(2026, 12, 7, 9);

    test('counts each calendar day once', () {
      var s = const ReviewPromptState();
      s = ReviewPromptPolicy.recordPlayDay(s, monday);
      s = ReviewPromptPolicy.recordPlayDay(s, monday.add(const Duration(hours: 10)));
      expect(s.playDays, 1);
      s = ReviewPromptPolicy.recordPlayDay(s, monday.add(const Duration(days: 1)));
      expect(s.playDays, 2);
      expect(s.lastPlayDay, '2026-12-08');
    });

    test('asks only from the third play day on', () {
      expect(ReviewPromptPolicy.shouldAsk(const ReviewPromptState(playDays: 2), monday), isFalse);
      expect(ReviewPromptPolicy.shouldAsk(const ReviewPromptState(playDays: 3), monday), isTrue);
    });

    test('asks again only after 120 days', () {
      final asked = ReviewPromptState(playDays: 10, lastAskedAt: monday);
      expect(ReviewPromptPolicy.shouldAsk(asked, monday.add(const Duration(days: 119))), isFalse);
      expect(ReviewPromptPolicy.shouldAsk(asked, monday.add(const Duration(days: 120))), isTrue);
    });
  });

  group('ReviewPrompter', () {
    late DateTime now;
    late MemoryReviewPromptStorage storage;
    late int requests;
    late bool storeAsked;

    ReviewPrompter prompter() => ReviewPrompter(
          storage: storage,
          clock: () => now,
          requestReview: () async {
            requests++;
            return storeAsked;
          },
        );

    setUp(() {
      now = DateTime(2026, 12, 1, 10);
      storage = MemoryReviewPromptStorage();
      requests = 0;
      storeAsked = true;
    });

    Future<void> playOn(int days) async {
      for (var i = 0; i < days; i++) {
        await prompter().recordPlayDay();
        now = now.add(const Duration(days: 1));
      }
    }

    test('does not ask before the third play day', () async {
      await playOn(2);
      expect(await prompter().maybeAsk(), isFalse);
      expect(requests, 0);
    });

    test('asks once on the third play day, then not again for 120 days', () async {
      await playOn(3);
      expect(await prompter().maybeAsk(), isTrue);
      expect(requests, 1);
      expect(await prompter().maybeAsk(), isFalse);
      now = now.add(const Duration(days: 120));
      expect(await prompter().maybeAsk(), isTrue);
      expect(requests, 2);
    });

    test('when the store could not ask (RuStore build), it tries again next time', () async {
      await playOn(3);
      storeAsked = false;
      expect(await prompter().maybeAsk(), isFalse);
      expect(storage.state.lastAskedAt, isNull);
    });

    test('a parent who opened the store page from the menu is not asked soon after', () async {
      await playOn(5);
      await prompter().markAsked();
      expect(await prompter().maybeAsk(), isFalse);
      expect(requests, 0);
    });

    test('a failing store or storage never throws', () async {
      await playOn(3);
      final failing = ReviewPrompter(storage: storage, clock: () => now, requestReview: () async => throw StateError('no store'));
      expect(await failing.maybeAsk(), isFalse);
    });
  });

  test('FileReviewPromptStorage keeps the state between launches', () async {
    final dir = await Directory.systemTemp.createTemp('yandee_review_');
    addTearDown(() => dir.delete(recursive: true));
    final storage = FileReviewPromptStorage(directory: () async => dir);
    expect((await storage.read()).playDays, 0);
    final at = DateTime(2026, 12, 8, 7, 30);
    await storage.write(ReviewPromptState(playDays: 4, lastPlayDay: '2026-12-08', lastAskedAt: at));
    final back = await FileReviewPromptStorage(directory: () async => dir).read();
    expect(back.playDays, 4);
    expect(back.lastPlayDay, '2026-12-08');
    expect(back.lastAskedAt, at);
  });
}
