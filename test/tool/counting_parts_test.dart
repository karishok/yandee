import 'package:flutter_test/flutter_test.dart';
import 'package:yandee/domain/counting/counting.dart';

import '../../tool/src/counting_parts.dart';
import '../../tool/src/voiceover_queue.dart';

void main() {
  test('every phrase is in exactly one part of at most ten', () {
    final parts = buildCountingParts();
    final ids = [for (final part in parts) ...part.clips.map((c) => c.id)];
    expect(ids.toSet(), CountingPhrases.allClips.map((c) => c.id).toSet());
    expect(ids.length, ids.toSet().length);
    for (final part in parts) {
      expect(part.clips.length, inInclusiveRange(1, 10));
    }
  });

  test('the parts are recording filters', () {
    for (final part in buildCountingParts()) {
      expect(isValidSceneFilter(part.filter), isTrue);
      expect(isGamePhrasesFilter(part.filter), isTrue);
    }
  });
}
