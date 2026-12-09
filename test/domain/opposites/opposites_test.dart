import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yandee/domain/opposites/opposites.dart';
import 'package:yandee/presentation/opposites/opposite_art.dart';

void main() {
  test('has ten pairs, each word once, each with a picture', () {
    expect(oppositePairs, hasLength(10));
    final ids = [for (final pair in oppositePairs) ...pair.sides.map((side) => side.id)];
    expect(ids.toSet(), hasLength(20));
    expect(ids.toSet(), OppositeArt.ids);
    expect({for (final pair in oppositePairs) pair.id}, hasLength(10));
  });

  test('every word is one clip, said with an exclamation', () {
    expect(OppositePhrases.allClips, hasLength(20));
    expect(OppositePhrases.allClips.first.id, 'word_big');
    expect(OppositePhrases.allClips.first.text, 'Большой!');
  });

  test('a tap says the word of the side tapped and remembers it', () {
    final game = OppositesGame();
    expect(game.pair.id, 'size');
    expect(game.pairHeard, isFalse);
    expect(game.tap(1).text, 'Маленький!');
    expect(game.pairHeard, isFalse);
    expect(game.tap(1).text, 'Маленький!');
    expect(game.tap(0).text, 'Большой!');
    expect(game.pairHeard, isTrue);
  });

  test('next goes on to the next pair, forgets the taps, and wraps around', () {
    final game = OppositesGame()..tap(0);
    game.next();
    expect(game.index, 1);
    expect(game.heard, isEmpty);
    for (var i = 1; i < game.pairCount; i++) {
      game.next();
    }
    expect(game.index, 0);
  });

  test('every picture file is in the app', () {
    for (final name in OppositeArt.assets) {
      expect(File(OppositeArt.asset(name)).existsSync(), isTrue, reason: name);
    }
  });
}
