import '../domain/voice/voice_line.dart';

/// The short sounds of the "Счёт" game, borrowed from "Монстрики": files in
/// `assets/audio/system/`.
enum CountingSfx {
  /// A treat jumps onto the tray.
  boing('monster_boing'),

  /// The monster eats.
  chomp('monster_chomp'),

  /// The monster goes away.
  leave('monster_leave'),

  /// The next monster pops in.
  pop('monster_pop');

  const CountingSfx(this.fileName);

  final String fileName;
}

/// Everything the "Счёт" screen needs to make a sound — the seam that lets
/// tests run the game with no audio plugin behind it.
abstract class CountingVoice {
  /// Says [line] — never over another line (the latest-only rule).
  /// Completes when it has been said, skipped or stopped.
  Future<void> say(VoiceLine line);

  /// Plays a sound on top of any speech.
  void playSfx(CountingSfx sfx);

  /// Silences the line being said and forgets the one waiting, if any.
  void stop();

  /// Releases the native players. Call exactly once.
  void dispose();
}
