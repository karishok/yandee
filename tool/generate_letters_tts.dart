import 'dart:io';

import 'src/letters_parts.dart';

/// Writes stand-in, computer-voice versions of the "Буквы" game's own clips
/// to `assets/audio/letters_tts/<id>.m4a`, so the game can be played before
/// they are recorded for real.
///
/// The app prefers a live recording (`assets/audio/letters/<id>.wav`)
/// whenever one exists; these files only fill the gaps. A letter sound that
/// already has a stand-in (some were cut from the scene recordings, which
/// sound far more like a drawn-out «м-м-м» than any computer voice) is
/// left as it is.
///
/// Same voice and treatment as the other games' stand-ins: the macOS `say`
/// command with the Russian voice "Milena", pitched up a little by `ffmpeg`.
///
/// Usage: `dart run tool/generate_letters_tts.dart`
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

  final outDir = Directory('assets/audio/letters_tts')..createSync(recursive: true);
  final clips = lettersRecordingOrder();
  final wanted = {for (final clip in clips) '${clip.id}.m4a'};
  for (final file in outDir.listSync().whereType<File>()) {
    final name = file.uri.pathSegments.last;
    if (name.endsWith('.m4a') && !wanted.contains(name)) {
      file.deleteSync();
      stdout.writeln('удалён лишний файл: ${file.path}');
    }
  }
  final temp = Directory.systemTemp.createTempSync('yandee_letters_tts_');
  try {
    for (final clip in clips) {
      final output = '${outDir.path}/${clip.id}.m4a';
      if (clip.id.startsWith('sound_') && File(output).existsSync()) continue;
      // «м-м-м» reads better to the voice as one long «ммм».
      final text = clip.id.startsWith('sound_') ? clip.text.replaceAll('-', '') : clip.text;
      final raw = '${temp.path}/${clip.id}.aiff';
      await _run('say', ['-v', voice, '-o', raw, text]);
      await _run('ffmpeg', [
        '-y',
        '-loglevel',
        'error',
        '-i',
        raw,
        '-af',
        'aresample=$outputRate,asetrate=${(outputRate * pitch).round()},'
            'aresample=$outputRate,atempo=${(tempo / pitch).toStringAsFixed(4)}',
        '-ac',
        '1',
        '-c:a',
        'aac',
        '-b:a',
        '48k',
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
