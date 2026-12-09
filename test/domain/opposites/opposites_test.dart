import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yandee/domain/opposites/opposites.dart';
import 'package:yandee/presentation/opposites/opposite_art.dart';

void main() {
  test('has nine pairs, each word once', () {
    expect(oppositePairs, hasLength(9));
    final ids = [for (final pair in oppositePairs) ...pair.sides.map((side) => side.id)];
    expect(ids.toSet(), hasLength(18));
    expect({for (final pair in oppositePairs) pair.id}, hasLength(9));
  });

  test('every word is one clip, said with an exclamation, plus the meow', () {
    final clips = OppositePhrases.allClips;
    expect(clips, hasLength(19));
    expect(clips.first.id, 'word_fast');
    expect(clips.first.text, 'Быстрый!');
    expect(clips.last, OppositePhrases.meow);
  });

  test('next goes round the pairs', () {
    final game = OppositesGame();
    expect(game.pair.id, 'speed');
    for (var i = 0; i < game.pairCount; i++) {
      game.next();
    }
    expect(game.index, 0);
  });

  test('every picture file is in the app', () {
    for (final name in OppositeArt.assets) {
      expect(File(OppositeArt.asset(name)).existsSync(), isTrue, reason: name);
    }
  });

  test('every word has a voice: recorded, or the stand-in', () {
    for (final clip in OppositePhrases.allClips) {
      final recorded = File('assets/audio/opposites/${clip.id}.wav').existsSync();
      final standIn = File('assets/audio/opposites_tts/${clip.id}.m4a').existsSync();
      expect(recorded || standIn, isTrue, reason: clip.id);
    }
  });
}
