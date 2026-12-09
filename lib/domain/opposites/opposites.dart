import '../voice/voice_line.dart';

export '../voice/voice_line.dart';

/// One end of a pair: a state the picture can be in, and its word.
class OppositeSide {
  const OppositeSide(this.id, this.word);

  /// Names the recording, e.g. `big`.
  final String id;

  /// The word, as shown and said aloud: «Большой».
  final String word;
}

/// One playground of the game: a single thing the child moves, tap by tap,
/// from one state to its opposite — a balloon blown up until it is big, a
/// train that grows long wagon by wagon. The voice names each end.
class OppositePair {
  const OppositePair(this.id, this.first, this.second);

  final String id;
  final OppositeSide first;
  final OppositeSide second;

  List<OppositeSide> get sides => [first, second];
}

/// Every pair, in the order the game shows them.
const oppositePairs = [
  OppositePair('speed', OppositeSide('fast', 'Быстрый'), OppositeSide('slow', 'Медленный')),
  OppositePair('length', OppositeSide('long', 'Длинный'), OppositeSide('short', 'Короткий')),
  OppositePair('height', OppositeSide('tall', 'Высокий'), OppositeSide('low', 'Низкий')),
  OppositePair('basket', OppositeSide('full', 'Полная'), OppositeSide('empty', 'Пустая')),
  OppositePair('apple', OppositeSide('whole', 'Целое'), OppositeSide('bitten', 'Надкусанное')),
  OppositePair('kennel', OppositeSide('inside', 'Внутри'), OppositeSide('outside', 'Снаружи')),
  OppositePair('sleep', OppositeSide('asleep', 'Спит'), OppositeSide('awake', 'Проснулся')),
  OppositePair('time', OppositeSide('day', 'День'), OppositeSide('night', 'Ночь')),
  OppositePair('balloon', OppositeSide('big', 'Большой'), OppositeSide('small', 'Маленький')),
];

/// Every phrase of the "Противоположности" game.
abstract final class OppositePhrases {
  /// «Большой!»
  static VoiceClip word(OppositeSide side) => VoiceClip('word_${side.id}', '${side.word}!');

  /// The cat says it as it wakes.
  static const meow = VoiceClip('meow', 'Мяу!');

  static VoiceLine say(OppositeSide side) => VoiceLine([word(side)]);

  /// Every clip, in the order they are recorded: pair by pair, then the rest.
  static List<VoiceClip> get allClips => [
        for (final pair in oppositePairs)
          for (final side in pair.sides) word(side),
        meow,
      ];
}

/// Which pair is on screen; after the last comes the first again.
class OppositesGame {
  OppositesGame({List<OppositePair> pairs = oppositePairs}) : _pairs = pairs;

  final List<OppositePair> _pairs;
  int _index = 0;

  int get index => _index;
  int get pairCount => _pairs.length;
  OppositePair get pair => _pairs[_index];

  void next() => _index = (_index + 1) % _pairs.length;
}

/// Finds a side of any pair by its id.
OppositeSide oppositeSide(String id) =>
    oppositePairs.expand((pair) => pair.sides).firstWhere((side) => side.id == id);
