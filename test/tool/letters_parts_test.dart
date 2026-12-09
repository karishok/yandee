import 'package:flutter_test/flutter_test.dart';
import 'package:yandee/domain/letters/letters.dart';

import '../../tool/src/letters_parts.dart';
import '../../tool/src/voiceover_queue.dart';

void main() {
  test('every clip of the game is in exactly one part of at most ten', () {
    final parts = buildLettersParts();
    final ids = [for (final part in parts) ...part.clips.map((c) => c.id)];
    expect(ids.toSet(), containsAll(letterClips.map((c) => c.id)));
    expect(ids.length, ids.toSet().length);
    for (final part in parts) {
      expect(part.clips.length, inInclusiveRange(1, 10));
    }
  });

  test('31 sounds, then 48 words, in eight parts', () {
    final clips = lettersRecordingOrder();
    expect(clips.take(31).every((c) => c.id.startsWith('sound_')), isTrue);
    expect(clips.skip(31), hasLength(48));
    expect(buildLettersParts(), hasLength(8));
  });

  test('the parts are recording filters', () {
    for (final part in buildLettersParts()) {
      expect(isValidSceneFilter(part.filter), isTrue);
      expect(isGamePhrasesFilter(part.filter), isTrue);
    }
  });
}
