import 'package:yandee/domain/letters/letters.dart';

/// One sitting's worth of "Буквы" phrases (at most ten), read in this order
/// into one recording and cut apart by
/// `tool/slice_voiceover.dart letters-<number>`.
class LettersPart {
  const LettersPart(this.number, this.title, this.clips);

  final int number;
  final String title;
  final List<VoiceClip> clips;

  String get filter => 'letters-$number';
}

/// The stork of «А» waits for its picture; its word is recorded with the
/// rest so the parts never shift when it arrives.
const _waitingWords = {'word_orange_fruit': VoiceClip('word_stork', 'Аист')};

/// Every clip to record, in recording order: the 31 letter sounds, then the
/// words the scenes don't already have, letter by letter.
List<VoiceClip> lettersRecordingOrder() => [
      for (final letter in letters) letter.sound,
      for (final letter in letters)
        for (final word in letter.words)
          if (word.clip != null) ...[word.clip!, if (_waitingWords[word.clipId] != null) _waitingWords[word.clipId]!],
    ];

/// Ten phrases to a part: first the sounds, then the words.
List<LettersPart> buildLettersParts() {
  final clips = lettersRecordingOrder();
  final parts = <LettersPart>[];
  for (var i = 0; i < clips.length; i += 10) {
    final chunk = clips.skip(i).take(10).toList();
    final sounds = chunk.every((c) => c.id.startsWith('sound_'));
    final words = chunk.every((c) => c.id.startsWith('word_'));
    parts.add(LettersPart(parts.length + 1, sounds ? 'Звуки букв' : (words ? 'Слова' : 'Звуки и слова'), chunk));
  }
  return parts;
}
