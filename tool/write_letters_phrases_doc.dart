import 'dart:io';

import 'src/letters_parts.dart';

/// Writes `docs/letters_phrases.md` — every sound and word of the "Буквы"
/// game to record, part by part, with its file name — from the game's own
/// list, so the document can't drift from the code.
///
/// Usage: `dart run tool/write_letters_phrases_doc.dart`
void main() {
  if (!File('pubspec.yaml').existsSync()) {
    stderr.writeln('Запусти из корня репозитория.');
    exitCode = 1;
    return;
  }
  File('docs/letters_phrases.md').writeAsStringSync(buildLettersPhrasesDoc());
  stdout.writeln('docs/letters_phrases.md');
}

String buildLettersPhrasesDoc() {
  final parts = buildLettersParts();
  final total = parts.fold<int>(0, (sum, part) => sum + part.clips.length);
  final out = StringBuffer()
    ..writeln('# Игра «Буквы» — звуки и слова для записи')
    ..writeln()
    ..writeln('<!-- Этот файл создан командой `dart run tool/write_letters_phrases_doc.dart`. '
        'Не правь его руками — правки пропадут при следующем запуске. -->')
    ..writeln()
    ..writeln('Всего **$total фраз** в **${parts.length} частях**: сначала звуки 31 буквы, потом слова, '
        'которых ещё нет в сценах. Слова из сцен (слон, мишка, автобус…) уже записаны. Одна часть — '
        'одна запись в Logic и одна команда. Как с «Монстриками»: фразы подряд сверху вниз, между ними '
        'молчать около 2 секунд, Bounce в WAV, файл — в папку `tool`, затем команда части.')
    ..writeln()
    ..writeln('## Как говорить звуки букв')
    ..writeln()
    ..writeln('- Это главный звук игры: буква «поёт» его, когда малыш её тапает. Говори так, как показываешь '
        'звук малышу. Не называй букву («бэ», «эм») — нужен сам звук.')
    ..writeln('- Протяжные (гласные, М, Н, Л, Р, В, Ф, З, С, Ж, Ш, Щ, Х) тяни 1–1,5 секунды: «м-м-м».')
    ..writeln('- Короткие (Б, Г, Д, К, П, Т, Ц, Ч) — три раза подряд, как пыхтит паровозик: «б-б-б». '
        'Паузы между ними совсем короткие, чтобы три звука остались одной фразой.')
    ..writeln('- Слова — ровно и радостно, как в сценах.')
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
