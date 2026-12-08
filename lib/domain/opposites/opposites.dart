import '../voice/voice_line.dart';

export '../voice/voice_line.dart';

/// What a picture does when it is tapped, so its movement shows the word:
/// a light balloon floats up, a heavy stone only shudders, a fast car
/// races off and a slow snail creeps.
enum OppositeMotion {
  /// A springy jump.
  hop,

  /// A slow, heavy jump with a squash on landing.
  heavyHop,

  /// Floats up, sways and comes back down.
  float,

  /// Shudders in place, too heavy to lift.
  shudder,

  /// Races off to the side and comes back.
  dash,

  /// Creeps forward a little and back, very slowly.
  creep,

  /// Rocks from side to side.
  sway,
}

/// One half of a pair: a picture and the word it shows.
class OppositeSide {
  const OppositeSide(this.id, this.word, this.motion);

  /// Names the picture and the recording, e.g. `big`.
  final String id;

  /// The word, as written under the picture and said aloud: «Большой».
  final String word;

  final OppositeMotion motion;
}

/// Two pictures that differ in one quality: «Большой» and «Маленький».
class OppositePair {
  const OppositePair(this.id, this.first, this.second);

  final String id;
  final OppositeSide first;
  final OppositeSide second;

  List<OppositeSide> get sides => [first, second];
}

/// Every pair, in the order the game shows them. Where it can, a pair is
/// the same thing twice, differing only in the quality named — the child
/// then has nothing else to tell the two pictures apart by.
const oppositePairs = [
  OppositePair('size', OppositeSide('big', 'Большой', OppositeMotion.heavyHop),
      OppositeSide('small', 'Маленький', OppositeMotion.hop)),
  OppositePair('heat', OppositeSide('hot', 'Горячий', OppositeMotion.sway),
      OppositeSide('cold', 'Холодный', OppositeMotion.shudder)),
  OppositePair('wetness', OppositeSide('wet', 'Мокрый', OppositeMotion.shudder),
      OppositeSide('dry', 'Сухой', OppositeMotion.hop)),
  OppositePair('cleanness', OppositeSide('clean', 'Чистый', OppositeMotion.hop),
      OppositeSide('dirty', 'Грязный', OppositeMotion.sway)),
  OppositePair('lid', OppositeSide('open', 'Открытый', OppositeMotion.hop),
      OppositeSide('closed', 'Закрытый', OppositeMotion.shudder)),
  OppositePair('fullness', OppositeSide('full', 'Полный', OppositeMotion.sway),
      OppositeSide('empty', 'Пустой', OppositeMotion.hop)),
  OppositePair('loudness', OppositeSide('loud', 'Громкий', OppositeMotion.shudder),
      OppositeSide('quiet', 'Тихий', OppositeMotion.creep)),
  OppositePair('speed', OppositeSide('fast', 'Быстрый', OppositeMotion.dash),
      OppositeSide('slow', 'Медленный', OppositeMotion.creep)),
  OppositePair('mood', OppositeSide('happy', 'Весёлый', OppositeMotion.hop),
      OppositeSide('sad', 'Грустный', OppositeMotion.sway)),
  OppositePair('length', OppositeSide('long', 'Длинный', OppositeMotion.dash),
      OppositeSide('short', 'Короткий', OppositeMotion.dash)),
  OppositePair('height', OppositeSide('tall', 'Высокий', OppositeMotion.sway),
      OppositeSide('low', 'Низкий', OppositeMotion.hop)),
  OppositePair('weight', OppositeSide('light', 'Лёгкий', OppositeMotion.float),
      OppositeSide('heavy', 'Тяжёлый', OppositeMotion.shudder)),
  OppositePair('firmness', OppositeSide('soft', 'Мягкий', OppositeMotion.heavyHop),
      OppositeSide('hard', 'Твёрдый', OppositeMotion.shudder)),
  OppositePair('girth', OppositeSide('fat', 'Толстый', OppositeMotion.heavyHop),
      OppositeSide('thin', 'Тонкий', OppositeMotion.hop)),
  OppositePair('amount', OppositeSide('many', 'Много', OppositeMotion.hop),
      OppositeSide('few', 'Мало', OppositeMotion.hop)),
];

/// Every phrase of the "Противоположности" game: one word per picture.
abstract final class OppositePhrases {
  /// «Большой!»
  static VoiceClip word(OppositeSide side) => VoiceClip('word_${side.id}', '${side.word}!');

  static VoiceLine say(OppositeSide side) => VoiceLine([word(side)]);

  /// Every clip, in the order they are recorded: pair by pair.
  static List<VoiceClip> get allClips => [
        for (final pair in oppositePairs)
          for (final side in pair.sides) word(side),
      ];
}

/// The rules of the game: one pair at a time; the child taps either
/// picture as often as they like, and moves on when they want to.
class OppositesGame {
  OppositesGame({List<OppositePair> pairs = oppositePairs}) : _pairs = pairs;

  final List<OppositePair> _pairs;
  int _index = 0;
  final Set<int> _heard = {};

  int get index => _index;
  int get pairCount => _pairs.length;
  OppositePair get pair => _pairs[_index];

  /// Which sides of the current pair ([0] first, [1] second) were tapped.
  Set<int> get heard => Set.unmodifiable(_heard);

  /// Both pictures of the pair have been heard: time to show the way on.
  bool get pairHeard => _heard.length == 2;

  /// The child tapped side [side] (0 or 1): what to say.
  VoiceLine tap(int side) {
    _heard.add(side);
    return OppositePhrases.say(pair.sides[side]);
  }

  /// Moves to the next pair; after the last comes the first again.
  void next() {
    _index = (_index + 1) % _pairs.length;
    _heard.clear();
  }
}
