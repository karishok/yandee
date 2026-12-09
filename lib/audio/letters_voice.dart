import '../domain/letters/letters.dart';

/// Everything the "Буквы" screen needs to make a sound — the seam that lets
/// tests run the game with no audio plugin behind it. Each call cuts off
/// whatever was being said: one tap, one sound, right away.
abstract class LettersVoice {
  /// The letter's drawn-out sound: «м-м-м». Completes when it has been said,
  /// or cut off.
  Future<void> sayLetter(Letter letter);

  /// The word under a picture: «Мишка».
  Future<void> sayWord(LetterWord word);

  /// What a tapped picture says: its own sound if it has one (a lion
  /// roars), else its word.
  Future<void> sayPicture(LetterWord word);

  /// «Где» — before the first question of the Find mode.
  Future<void> sayWhere();

  /// «Попробуй ещё раз» — after a wrong letter in the Find mode, the same
  /// recording the scenes' Find mode uses.
  Future<void> sayTryAgain();

  /// Silences whatever is being said.
  void stop();

  /// Releases the native players. Call exactly once.
  void dispose();
}
