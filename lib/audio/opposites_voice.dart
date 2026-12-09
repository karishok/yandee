import '../domain/voice/voice_line.dart';

/// The short sounds of the "Противоположности" game.
enum OppositeSound {
  /// A wagon couples on, a new balloon or pair comes in.
  pop('audio/system/monster_pop.wav'),

  /// The balloon bursts, the basket tips over.
  boing('audio/system/monster_boing.wav'),

  /// A bite out of the apple.
  chomp('audio/system/monster_chomp.wav'),

  /// The puppy jumps out of its kennel.
  bark('demo_content/farm/dog_sound.wav'),

  /// The balloon at its biggest, the basket full.
  clap('audio/system/monster_clap.wav');

  const OppositeSound(this.asset);

  /// Path under `assets/`.
  final String asset;
}

/// Everything the "Противоположности" screen needs to make a sound — the
/// seam that lets tests run the game with no audio plugin behind it.
abstract class OppositesVoice {
  /// Says [line] — never over another line (the latest-only rule).
  /// Completes when it has been said, skipped or stopped.
  Future<void> say(VoiceLine line);

  /// Plays [sound] on top of whatever else is sounding.
  void play(OppositeSound sound);

  /// Silences the line being said and forgets the one waiting, if any.
  void stop();

  /// Releases the native players. Call exactly once.
  void dispose();
}
