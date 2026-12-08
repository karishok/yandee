import 'package:yandee/platform/review_prompt.dart';

/// Keeps [ReviewPromptState] in memory, so tests need no file system.
class MemoryReviewPromptStorage implements ReviewPromptStorage {
  MemoryReviewPromptStorage([this.state = const ReviewPromptState()]);

  ReviewPromptState state;

  @override
  Future<ReviewPromptState> read() async => state;

  @override
  Future<void> write(ReviewPromptState next) async => state = next;
}
