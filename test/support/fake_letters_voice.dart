import 'package:yandee/audio/letters_voice.dart';
import 'package:yandee/domain/letters/letters.dart';

/// Records what the "Буквы" screen asked to hear, playing nothing.
class FakeLettersVoice implements LettersVoice {
  /// Every request, in order: `letter:М`, `word:Мишка`, `picture:Мишка`, `where`, `try_again`.
  final List<String> said = [];
  int stopCalls = 0;
  bool disposeCalled = false;

  @override
  Future<void> sayLetter(Letter letter) async => said.add('letter:${letter.char}');

  @override
  Future<void> sayWord(LetterWord word) async => said.add('word:${word.word}');

  @override
  Future<void> sayPicture(LetterWord word) async => said.add('picture:${word.word}');

  @override
  Future<void> sayWhere() async => said.add('where');

  @override
  Future<void> sayTryAgain() async => said.add('try_again');

  @override
  void stop() => stopCalls++;

  @override
  void dispose() => disposeCalled = true;
}
