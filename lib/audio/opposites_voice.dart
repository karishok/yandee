import '../domain/voice/voice_line.dart';

/// Everything the "Противоположности" screen needs to make a sound — the
/// seam that lets tests run the game with no audio plugin behind it.
abstract class OppositesVoice {
  /// Says [line] — never over another line (the latest-only rule).
  /// Completes when it has been said, skipped or stopped.
  Future<void> say(VoiceLine line);

  /// The short "pop" of a new pair coming in, on top of any speech.
  void playPop();

  /// Silences the line being said and forgets the one waiting, if any.
  void stop();

  /// Releases the native players. Call exactly once.
  void dispose();
}
