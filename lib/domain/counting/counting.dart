import 'dart:math' as math;

import '../monsters/monster_color.dart';
import '../monsters/monster_food.dart';
import '../voice/voice_line.dart';

export '../monsters/monster_color.dart';
export '../monsters/monster_food.dart';
export '../voice/voice_line.dart';

/// A treat the "Счёт" game counts, with the three noun forms Russian needs
/// after a number: «одно яблоко», «два яблока», «пять яблок».
class CountingTreat {
  const CountingTreat(this.color, this.kind, this.few, this.many, {String? one, Gender? gender})
      : _one = one,
        _gender = gender;

  /// The monster colour it belongs to; also picks its picture.
  final MonsterColor color;
  final FoodKind kind;

  /// After 2, 3 and 4: «яблока».
  final String few;

  /// After 5: «яблок».
  final String many;

  /// The singular when it differs from the "Монстрики" name: there the
  /// treat is «клубника», here one counts «клубнички».
  final String? _one;
  final Gender? _gender;

  /// After 1: «яблоко».
  String get one => _one ?? kind.noun;

  /// The noun after [count]: «яблоко», «яблока» or «яблок».
  String noun(int count) => count == 1 ? one : (count < 5 ? few : many);

  Gender get gender => _gender ?? kind.gender;

  /// Names the treat in clip ids: `red_apple`.
  String get id => '${color.name}_${kind.fileId}';
}

/// The treats the game counts: one or more per monster, each of which
/// reads well in a row — no peas or rice, nothing uncountable.
const countingTreats = [
  CountingTreat(MonsterColor.red, FoodKind.apple, 'яблока', 'яблок'),
  CountingTreat(MonsterColor.red, FoodKind.strawberry, 'клубнички', 'клубничек', one: 'клубничка'),
  CountingTreat(MonsterColor.red, FoodKind.tomato, 'помидора', 'помидоров'),
  CountingTreat(MonsterColor.yellow, FoodKind.banana, 'банана', 'бананов'),
  CountingTreat(MonsterColor.yellow, FoodKind.lemon, 'лимона', 'лимонов'),
  CountingTreat(MonsterColor.green, FoodKind.pear, 'груши', 'груш'),
  CountingTreat(MonsterColor.green, FoodKind.cucumber, 'огурца', 'огурцов'),
  CountingTreat(MonsterColor.orange, FoodKind.carrot, 'морковки', 'морковок'),
  CountingTreat(MonsterColor.orange, FoodKind.mandarin, 'мандарина', 'мандаринов'),
  CountingTreat(MonsterColor.pink, FoodKind.donut, 'пончика', 'пончиков'),
  CountingTreat(MonsterColor.brown, FoodKind.cookie, 'печеньки', 'печенек', one: 'печенька', gender: Gender.feminine),
  CountingTreat(MonsterColor.brown, FoodKind.mushroom, 'гриба', 'грибов'),
  CountingTreat(MonsterColor.brown, FoodKind.nut, 'ореха', 'орехов'),
  CountingTreat(MonsterColor.blue, FoodKind.plum, 'сливы', 'слив'),
  CountingTreat(MonsterColor.blue, FoodKind.candy, 'конфеты', 'конфет'),
  CountingTreat(MonsterColor.purple, FoodKind.lollipop, 'леденца', 'леденцов'),
  CountingTreat(MonsterColor.purple, FoodKind.eggplant, 'баклажана', 'баклажанов'),
  CountingTreat(MonsterColor.white, FoodKind.egg, 'яйца', 'яиц'),
];

/// The most treats in one round.
const maxCount = 5;

/// The number word for [count], agreeing with a noun of [gender]:
/// «одна», «два», «две», «три».
String numberWord(int count, Gender gender) => switch (count) {
      1 => switch (gender) { Gender.masculine => 'один', Gender.feminine => 'одна', Gender.neuter => 'одно' },
      2 => gender == Gender.feminine ? 'две' : 'два',
      3 => 'три',
      4 => 'четыре',
      5 => 'пять',
      _ => throw ArgumentError.value(count, 'count', 'from 1 to $maxCount'),
    };

String _capital(String s) => s[0].toUpperCase() + s.substring(1);

/// Everything the game says, each a clip of its own.
abstract final class CountingPhrases {
  /// One number word on its own, said on each tap but the last: «Две!».
  /// One and two have a clip per gender; three and up one for all.
  static VoiceClip count(int count, Gender gender) {
    final suffix = switch (count) {
      1 => '_${_genderId(gender)}',
      2 => gender == Gender.feminine ? '_f' : '_m',
      _ => '',
    };
    return VoiceClip('count_$count$suffix', '${_capital(numberWord(count, gender))}!');
  }

  /// How many and of what: «Три банана!». Said when the treats come in,
  /// and again on the tap that puts the last one on the tray.
  static VoiceClip amount(CountingTreat treat, int count) =>
      VoiceClip('qty_${treat.id}_$count', '${_capital(numberWord(count, treat.gender))} ${treat.noun(count)}!');

  static String _genderId(Gender gender) => switch (gender) {
        Gender.masculine => 'm',
        Gender.feminine => 'f',
        Gender.neuter => 'n',
      };

  /// Every clip the game can say, for recording and the computer voice.
  static List<VoiceClip> get allClips {
    final clips = <VoiceClip>{};
    for (final gender in Gender.values) {
      for (var n = 1; n <= maxCount; n++) {
        clips.add(count(n, gender));
      }
    }
    for (final treat in countingTreats) {
      for (var n = 1; n <= maxCount; n++) {
        clips.add(amount(treat, n));
      }
    }
    return clips.toList();
  }
}

/// The rules of "Счёт": a few treats of one kind lie on the kitchen wall,
/// and each tap puts one on the monster's tray while the voice counts. The
/// game names how many at the start and on the last tap — «Три банана!»,
/// «Один!», «Два!», «Три банана!» — then the monster eats them and the next
/// monster comes with other treats. Nothing can go wrong and nothing is
/// asked: the child's tap is the counting.
class CountingGame {
  CountingGame({math.Random? random}) : _random = random ?? math.Random() {
    _newRound();
  }

  final math.Random _random;
  final List<CountingTreat> _deck = [];
  late CountingTreat _treat;
  late int _count;
  int _counted = 0;
  int _round = 0;

  CountingTreat get treat => _treat;

  /// How many treats this round.
  int get count => _count;

  /// How many are on the tray already.
  int get counted => _counted;

  bool get done => _counted == _count;

  /// Goes up by one each round, so the screen can tell rounds apart.
  int get round => _round;

  /// What to say as the treats come in: «Три банана!».
  VoiceLine get intro => VoiceLine([CountingPhrases.amount(_treat, _count)]);

  /// Puts one more treat on the tray and says what to say: the next number
  /// word, or how many in all on the last one. Null once all are counted.
  VoiceLine? tap() {
    if (done) return null;
    _counted++;
    return VoiceLine([
      done ? CountingPhrases.amount(_treat, _count) : CountingPhrases.count(_counted, _treat.gender),
    ]);
  }

  /// Brings the next monster with other treats.
  void next() => _newRound();

  void _newRound() {
    final previous = _round == 0 ? null : _treat;
    // Never the same monster twice in a row: if only its treats are left,
    // shuffle in the next deck.
    bool other(CountingTreat t) => t.color != previous?.color;
    if (!_deck.any(other)) _deck.addAll(countingTreats.toList()..shuffle(_random));
    final i = _deck.indexWhere(other);
    _treat = _deck.removeAt(i);
    final before = _round == 0 ? 0 : _count;
    _count = _pickCount();
    // The same number twice in a row only now and then.
    if (_count == before && _random.nextDouble() < .7) _count = _pickCount();
    _counted = 0;
    _round++;
  }

  /// Mostly one to three: before three, children learn numbers one by one,
  /// so four and five come only now and then.
  int _pickCount() {
    final r = _random.nextDouble();
    if (r < .22) return 1;
    if (r < .55) return 2;
    if (r < .88) return 3;
    if (r < .96) return 4;
    return 5;
  }
}
