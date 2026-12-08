import 'dart:io';

import 'package:yandee/domain/opposites/opposites.dart';

/// Writes stand-in, computer-voice versions of every word of the
/// "Противоположности" game to `assets/audio/opposites_tts/<id>.m4a`, so the
/// game can be played before the words are recorded for real.
///
/// The app prefers a live recording (`assets/audio/opposites/<id>.wav`)
/// whenever one exists; these files only fill the gaps.
///
/// Same voice and treatment as the "Монстрики" stand-ins
/// (`tool/generate_monster_tts.dart`): the macOS `say` command with the
/// Russian voice "Milena", pitched up a little by `ffmpeg`. «Громкий!» is
/// made louder and «Тихий!» much softer, so the word sounds like itself.
///
/// Usage: `dart run tool/generate_opposites_tts.dart`
Future<void> main() async {
  if (!File('pubspec.yaml').existsSync()) {
    stderr.writeln('Запусти из корня репозитория.');
    exitCode = 1;
    return;
  }

  const voice = 'Milena';
  const outputRate = 22050;
  const pitch = 1.12;
  const tempo = 0.95;
  // Loudness by word, in decibels; the rest are left as they are.
  const gain = {'word_loud': 4, 'word_quiet': -14};

  final outDir = Directory('assets/audio/opposites_tts')..createSync(recursive: true);
  final wanted = {for (final clip in OppositePhrases.allClips) '${clip.id}.m4a'};
  for (final file in outDir.listSync().whereType<File>()) {
    final name = file.uri.pathSegments.last;
    if (name.endsWith('.m4a') && !wanted.contains(name)) {
      file.deleteSync();
      stdout.writeln('удалён лишний файл: ${file.path}');
    }
  }
  final temp = Directory.systemTemp.createTempSync('yandee_opposites_tts_');
  try {
    for (final clip in OppositePhrases.allClips) {
      final raw = '${temp.path}/${clip.id}.aiff';
      // «Тихий» is said slowly, as if not to wake anyone.
      final slow = clip.id == 'word_quiet' ? ['-r', '120'] : <String>[];
      await _run('say', ['-v', voice, ...slow, '-o', raw, clip.text]);

      final output = '${outDir.path}/${clip.id}.m4a';
      await _run('ffmpeg', [
        '-y', '-loglevel', 'error',
        '-i', raw,
        '-af', 'aresample=$outputRate,asetrate=${(outputRate * pitch).round()},'
            'aresample=$outputRate,atempo=${(tempo / pitch).toStringAsFixed(4)},'
            'volume=${gain[clip.id] ?? 0}dB',
        '-ac', '1',
        '-c:a', 'aac',
        '-b:a', '48k',
        output,
      ]);
      stdout.writeln('${clip.text} -> $output');
    }
  } finally {
    temp.deleteSync(recursive: true);
  }
}

Future<void> _run(String executable, List<String> arguments) async {
  final result = await Process.run(executable, arguments);
  if (result.exitCode != 0) {
    stderr.writeln('$executable ${arguments.join(' ')}\n${result.stderr}');
    throw ProcessException(executable, arguments, 'failed', result.exitCode);
  }
}
