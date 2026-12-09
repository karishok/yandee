import 'dart:io';

import 'src/counting_parts.dart';

/// Writes `docs/counting_phrases.md` — every phrase of the "Счёт" game to
/// record, part by part, with its file name — from the game's own phrase
/// list, so the document can't drift from the code.
///
/// Usage: `dart run tool/write_counting_phrases_doc.dart`
void main() {
  if (!File('pubspec.yaml').existsSync()) {
    stderr.writeln('Запусти из корня репозитория.');
    exitCode = 1;
    return;
  }
  File('docs/counting_phrases.md').writeAsStringSync(buildCountingPhrasesDoc());
  stdout.writeln('docs/counting_phrases.md');
}

String buildCountingPhrasesDoc() {
  final parts = buildCountingParts();
  final total = parts.fold<int>(0, (sum, part) => sum + part.clips.length);
  final out = StringBuffer()
    ..writeln('# Игра «Счёт» — фразы для записи')
    ..writeln()
    ..writeln('<!-- Этот файл создан командой `dart run tool/write_counting_phrases_doc.dart`. '
        'Не правь его руками — правки пропадут при следующем запуске. -->')
    ..writeln()
    ..writeln('Всего **$total фраз** в **${parts.length} частях**. Одна часть — одна запись в Logic '
        'и одна команда. Записывают так же, как фразы «Монстриков» (`docs/monsters_phrases.md`): '
        'фразы подряд сверху вниз, между ними молчать около 2 секунд, Bounce в WAV, файл — в папку '
        '`tool`, затем команда части.')
    ..writeln()
    ..writeln('Названия еды из «Монстриков» («Красное яблоко») здесь не подходят: после числа '
        'слово меняется («три яблока», «пять яблок»), поэтому каждая фраза записана целиком.')
    ..writeln()
    ..writeln('## Советы по интонации')
    ..writeln()
    ..writeln('- Числа в части 1 — коротко и радостно, как будто считаешь вместе с малышом.')
    ..writeln('- «Три яблока!» — с восторгом: фраза звучит и в начале раунда, и на последнем тапе.')
    ..writeln();
  for (final part in parts) {
    out
      ..writeln('## Часть ${part.number}. ${part.title}')
      ..writeln()
      ..writeln('${part.clips.length} фраз. Команда после записи:')
      ..writeln()
      ..writeln('```bash')
      ..writeln('dart run tool/slice_voiceover.dart ${part.filter} запись.wav')
      ..writeln('```')
      ..writeln()
      ..writeln('| № | Что сказать | Файл |')
      ..writeln('|---|---|---|');
    for (var i = 0; i < part.clips.length; i++) {
      final clip = part.clips[i];
      out.writeln('| ${i + 1} | ${clip.text} | `${clip.id}.wav` |');
    }
    out.writeln();
  }
  return out.toString();
}
