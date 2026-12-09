import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yandee/domain/letters/letters.dart';

void main() {
  test('31 letters: the alphabet without Ъ and Ь, in order', () {
    expect(letters.map((l) => l.char).join(), 'АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЫЭЮЯ');
  });

  test('every letter brings out two to four pictures', () {
    for (final letter in letters) {
      expect(letter.words.length, inInclusiveRange(2, 4), reason: letter.char);
    }
  });

  test('every word starts with its letter, and Ы words hold it', () {
    for (final letter in letters) {
      for (final word in letter.words) {
        final w = word.word.toUpperCase();
        expect(letter.char == 'Ы' ? w.contains('Ы') : w.startsWith(letter.char), isTrue, reason: word.word);
      }
    }
  });

  test('every picture and every borrowed sound is in the app', () {
    for (final letter in letters) {
      for (final word in letter.words) {
        expect(File(word.picture).existsSync(), isTrue, reason: word.picture);
        for (final asset in [word.voiceAsset, word.soundAsset]) {
          if (asset != null) expect(File(asset).existsSync(), isTrue, reason: asset);
        }
      }
    }
  });

  test('clip ids are unique', () {
    final ids = letterClips.map((c) => c.id).toList();
    expect(ids.toSet().length, ids.length);
  });
}
