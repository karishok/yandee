import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:yandee/domain/counting/counting.dart';

CountingTreat _treat(FoodKind kind) => countingTreats.firstWhere((t) => t.kind == kind);

void main() {
  test('number words agree with the treat', () {
    expect(CountingPhrases.amount(_treat(FoodKind.apple), 1).text, 'Одно яблоко!');
    expect(CountingPhrases.amount(_treat(FoodKind.pear), 2).text, 'Две груши!');
    expect(CountingPhrases.amount(_treat(FoodKind.banana), 3).text, 'Три банана!');
    expect(CountingPhrases.amount(_treat(FoodKind.egg), 5).text, 'Пять яиц!');
    expect(CountingPhrases.amount(_treat(FoodKind.cookie), 2).text, 'Две печеньки!');
    expect(CountingPhrases.count(1, Gender.neuter).text, 'Одно!');
    expect(CountingPhrases.count(2, Gender.feminine).text, 'Две!');
    expect(CountingPhrases.count(3, Gender.feminine).id, CountingPhrases.count(3, Gender.masculine).id);
  });

  test('there are eight number words and five phrases per treat', () {
    final ids = CountingPhrases.allClips.map((c) => c.id).toSet();
    expect(ids.length, CountingPhrases.allClips.length);
    expect(ids.where((id) => id.startsWith('count_')), hasLength(8));
    expect(ids.where((id) => id.startsWith('qty_')), hasLength(countingTreats.length * 5));
  });

  test('a round names the amount, counts each tap and names the amount again on the last', () {
    final game = CountingGame(random: math.Random(1));
    final treat = game.treat;
    final n = game.count;
    final amount = CountingPhrases.amount(treat, n).text;
    expect(game.intro.text, amount);
    final heard = [for (var i = 0; i < n; i++) game.tap()!.text];
    expect(heard.last, amount);
    for (var i = 0; i < n - 1; i++) {
      expect(heard[i], CountingPhrases.count(i + 1, treat.gender).text);
    }
    expect(game.done, isTrue);
    expect(game.tap(), isNull);
  });

  test('rounds are mostly one to three, and the monster changes every round', () {
    final game = CountingGame(random: math.Random(7));
    final counts = <int>[];
    for (var i = 0; i < 400; i++) {
      final before = game.treat.color;
      game.next();
      expect(game.treat.color, isNot(before));
      expect(game.count, inInclusiveRange(1, maxCount));
      counts.add(game.count);
    }
    final small = counts.where((c) => c <= 3).length;
    expect(small / counts.length, greaterThan(.8));
    expect(counts.toSet(), containsAll([1, 2, 3, 4, 5]));
  });
}
