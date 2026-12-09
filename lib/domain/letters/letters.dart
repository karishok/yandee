import '../voice/voice_line.dart';

export '../voice/voice_line.dart';

part 'letters_list.dart';

/// One picture a letter brings out in the "Буквы" game, with the word it
/// starts (or, for Ы, holds the sound of).
class LetterWord {
  /// A word from one of the picture scenes: its name and its sound are
  /// already recorded there, the files are played as they are.
  const LetterWord.scene(this.word, {required this.picture, required String voice, String? sound})
      : voiceAsset = voice,
        soundAsset = sound,
        clipId = null;

  /// A word recorded for this game: `assets/audio/letters/<clipId>.wav`,
  /// with a computer-voice stand-in until it is.
  const LetterWord.recorded(this.word, {required this.picture, required String this.clipId})
      : voiceAsset = null,
        soundAsset = null;

  /// The word as written under the picture: «Слон».
  final String word;

  /// The picture's asset path.
  final String picture;

  /// For a scene word: the recorded name.
  final String? voiceAsset;

  /// For a scene word with a sound of its own (an animal's call, a bus):
  /// played when the child taps the picture.
  final String? soundAsset;

  /// For a word recorded for this game: its clip id.
  final String? clipId;

  /// The clip to say, for a word recorded for this game.
  VoiceClip? get clip => clipId == null ? null : VoiceClip(clipId!, word);
}

/// A letter of the "Буквы" game: the sound it "sings" when tapped and the
/// pictures it brings out, one per tap.
class Letter {
  const Letter(this.char, {required this.id, required this.soundText, required this.color, required this.words});

  /// The capital letter: «М».
  final String char;

  /// Latin name used in file names: `m`, `shch`.
  final String id;

  /// How the sound is read when recording: «м-м-м».
  final String soundText;

  /// The letter's colour, as ARGB (the domain stays free of Flutter).
  final int color;
  final List<LetterWord> words;

  /// The letter's sound, drawn out.
  VoiceClip get sound => VoiceClip('sound_$id', soundText);
}

/// Every clip the game says that is recorded for it: the letters' sounds,
/// then the words not borrowed from the scenes.
List<VoiceClip> get letterClips => [
      for (final letter in letters) letter.sound,
      for (final letter in letters)
        for (final word in letter.words)
          if (word.clip != null) word.clip!,
    ];
