import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:path_provider/path_provider.dart';

import 'external_links.dart';

/// What the app remembers, on the device only, about asking for a rating:
/// on how many different days Yandee was opened, and when the store's
/// rating sheet was last asked for. Nothing here leaves the device.
@immutable
class ReviewPromptState {
  const ReviewPromptState({this.playDays = 0, this.lastPlayDay, this.lastAskedAt});

  factory ReviewPromptState.fromJson(Map<String, Object?> json) => ReviewPromptState(
        playDays: (json['playDays'] as num?)?.toInt() ?? 0,
        lastPlayDay: json['lastPlayDay'] as String?,
        lastAskedAt: DateTime.tryParse(json['lastAskedAt'] as String? ?? ''),
      );

  /// Different calendar days the app was opened on.
  final int playDays;

  /// The last of those days, as `yyyy-mm-dd` in local time.
  final String? lastPlayDay;

  /// When the rating sheet was last asked for, or the parent opened the
  /// store page themselves from «Оценить Yandee».
  final DateTime? lastAskedAt;

  Map<String, Object?> toJson() => {
        'playDays': playDays,
        if (lastPlayDay != null) 'lastPlayDay': lastPlayDay,
        if (lastAskedAt != null) 'lastAskedAt': lastAskedAt!.toIso8601String(),
      };
}

/// When a parent may be asked to rate Yandee: only after the family has
/// come back to it on a few different days, and then rarely. Where it is
/// asked (only when a parent leaves the parents menu, behind the gate) is
/// up to the caller.
abstract final class ReviewPromptPolicy {
  /// Opened on at least this many different days.
  static const minPlayDays = 3;

  /// At least this long since the last ask. The stores add their own,
  /// stricter limits on top (Apple shows the sheet at most 3 times a year).
  static const minGap = Duration(days: 120);

  static String dayKey(DateTime now) =>
      '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

  static ReviewPromptState recordPlayDay(ReviewPromptState state, DateTime now) {
    final today = dayKey(now);
    if (state.lastPlayDay == today) return state;
    return ReviewPromptState(playDays: state.playDays + 1, lastPlayDay: today, lastAskedAt: state.lastAskedAt);
  }

  static bool shouldAsk(ReviewPromptState state, DateTime now) {
    if (state.playDays < minPlayDays) return false;
    final last = state.lastAskedAt;
    return last == null || now.difference(last) >= minGap;
  }

  static ReviewPromptState asked(ReviewPromptState state, DateTime now) =>
      ReviewPromptState(playDays: state.playDays, lastPlayDay: state.lastPlayDay, lastAskedAt: now);
}

/// Where [ReviewPromptState] is kept.
abstract class ReviewPromptStorage {
  Future<ReviewPromptState> read();
  Future<void> write(ReviewPromptState state);
}

/// A small JSON file in the app's private support folder.
class FileReviewPromptStorage implements ReviewPromptStorage {
  const FileReviewPromptStorage({this.directory = getApplicationSupportDirectory});

  final Future<Directory> Function() directory;

  Future<File> _file() async => File('${(await directory()).path}/review_prompt.json');

  @override
  Future<ReviewPromptState> read() async {
    try {
      final file = await _file();
      if (!await file.exists()) return const ReviewPromptState();
      return ReviewPromptState.fromJson(jsonDecode(await file.readAsString()) as Map<String, Object?>);
    } catch (_) {
      return const ReviewPromptState();
    }
  }

  @override
  Future<void> write(ReviewPromptState state) async {
    final file = await _file();
    await file.parent.create(recursive: true);
    await file.writeAsString(jsonEncode(state.toJson()));
  }
}

/// Asks the store to show its own rating sheet; true if it was asked.
/// The store decides whether the sheet actually appears.
typedef ReviewRequester = Future<bool> Function();

/// The system rating sheet: StoreKit's on iOS, Google Play's in-app review
/// on an Android build installed from Google Play. Nowhere else — RuStore
/// and sideloaded builds have no such sheet, so their parents rate from the
/// menu. No network calls of our own: the store's sheet does its own.
Future<bool> requestSystemReview() async {
  switch (defaultTargetPlatform) {
    case TargetPlatform.iOS:
      break;
    case TargetPlatform.android:
      if (await readInstallerStore() != googlePlayInstaller) return false;
    default:
      return false;
  }
  final review = InAppReview.instance;
  if (!await review.isAvailable()) return false;
  await review.requestReview();
  return true;
}

/// Counts play days and, when [ReviewPromptPolicy] allows, asks the store
/// for its rating sheet. Never throws: a rating prompt is not worth a crash.
class ReviewPrompter {
  ReviewPrompter({
    ReviewPromptStorage? storage,
    ReviewRequester? requestReview,
    DateTime Function()? clock,
  })  : _storage = storage ?? const FileReviewPromptStorage(),
        _requestReview = requestReview ?? requestSystemReview,
        _clock = clock ?? DateTime.now;

  /// The app's one prompter, with the real file and the real store sheet.
  static final instance = ReviewPrompter();

  final ReviewPromptStorage _storage;
  final ReviewRequester _requestReview;
  final DateTime Function() _clock;

  /// Call once when the app starts.
  Future<void> recordPlayDay() async {
    try {
      final state = await _storage.read();
      final next = ReviewPromptPolicy.recordPlayDay(state, _clock());
      if (!identical(next, state)) await _storage.write(next);
    } catch (_) {}
  }

  /// Call when a parent leaves the parents menu. Returns true if the store
  /// was asked for its rating sheet.
  Future<bool> maybeAsk() async {
    try {
      final state = await _storage.read();
      final now = _clock();
      if (!ReviewPromptPolicy.shouldAsk(state, now)) return false;
      if (!await _requestReview()) return false;
      await _storage.write(ReviewPromptPolicy.asked(state, now));
      return true;
    } catch (_) {
      return false;
    }
  }

  /// The parent opened the store page from «Оценить Yandee»: don't ask
  /// them again for a while.
  Future<void> markAsked() async {
    try {
      await _storage.write(ReviewPromptPolicy.asked(await _storage.read(), _clock()));
    } catch (_) {}
  }
}
