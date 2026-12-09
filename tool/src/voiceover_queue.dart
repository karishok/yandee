import 'dart:io';

import 'counting_parts.dart';
import 'letters_parts.dart';
import 'monsters_parts.dart';
import 'scene_vocabulary.dart';
import 'shapes_parts.dart';
import 'voiceover_tasks.dart';

/// Placeholder WAVs written by `generate_placeholder_assets.dart` are
/// always exactly this many bytes (0.4s of silence at 8000 Hz, 16-bit
/// mono — see `tool/src/placeholder_wav.dart`). A file at any other size
/// has already been recorded over.
const placeholderWavSizeBytes = 6444;

/// True if nobody has recorded over [file] yet — it's missing, or still
/// exactly the placeholder's byte size.
bool isUnrecorded(File file) {
  if (!file.existsSync()) return true;
  return file.lengthSync() == placeholderWavSizeBytes;
}

/// The filter value that selects every phrase of the "Монстрики" game.
const monstersFilter = 'monsters';

/// The filter value that selects the parents menu's phrases.
const parentsFilter = 'parents';

bool _isParentsTask(VoiceoverTask task) => parentsPhrases.any((p) => p.outputPath == task.outputPath);

/// The "Монстрики" phrases in parts of 5–10, so they can be recorded in
/// short sittings instead of all in one go: `monsters-1` … `monsters-10`.
final List<MonstersPart> _monstersParts = buildMonstersParts();

/// Every filter value that selects "Монстрики" phrases: the whole set
/// first, then each part.
final List<String> monstersFilters = [
  monstersFilter,
  for (final part in _monstersParts) part.filter,
];

/// How long a silence has to be, in a single-take recording of "Монстрики"
/// phrases, to count as the gap between two phrases rather than a pause
/// inside one — for phrases that are several sentences long («Спасибо!
/// Пока-пока!») and so have pauses of their own.
const double monstersPhraseGapMs = 900;

/// The same, for phrases said in one breath («Я красный!», «Красная
/// клубника»): there any half-second of silence is a gap between two of
/// them, exactly as with the single words of a scene.
const double monstersShortPhraseGapMs = 500;

// A phrase has a pause of its own if a sentence ends, or a dash or comma
// falls, somewhere before its last word. The leading dash of «— синему!»
// is punctuation for the reader, not a pause.
final RegExp _innerPause = RegExp(r'[!?.,—]\s+\S');

bool _hasInnerPause(String text) => _innerPause.hasMatch(text.replaceFirst(RegExp(r'^—\s*'), ''));

/// The silence that separates two phrases in a recording of the
/// "Монстрики" part [filter] selects: long if any phrase of that part has
/// a pause inside it, short if every phrase is said in one breath.
double monstersPhraseGapMsFor(String filter) {
  final clips = filter == monstersFilter
      ? _monstersParts.expand((part) => part.clips)
      : _monstersParts.firstWhere((part) => part.filter == filter).clips;
  return clips.any((clip) => _hasInnerPause(clip.text)) ? monstersPhraseGapMs : monstersShortPhraseGapMs;
}

/// True if [filter] is about the "Монстрики" game at all.
bool isMonstersFilter(String? filter) => filter != null && monstersFilters.contains(filter);

bool _matchesMonstersFilter(VoiceoverTask task, String filter) {
  if (!task.outputPath.startsWith(monstersVoiceoverDir)) return false;
  if (filter == monstersFilter) return true;
  final part = _monstersParts.firstWhere((part) => part.filter == filter);
  return part.clips.any((clip) => task.outputPath == '$monstersVoiceoverDir${clip.id}.wav');
}

/// The filter value that selects every phrase of the "Фигурки" game.
const shapesFilter = 'shapes';

final List<ShapesPart> _shapesParts = buildShapesParts();

/// Every filter value that selects "Фигурки" phrases: the whole set, then
/// each part (`shapes-1` … `shapes-3`).
final List<String> shapesFilters = [shapesFilter, for (final part in _shapesParts) part.filter];

/// True if [filter] is about the "Фигурки" game at all.
bool isShapesFilter(String? filter) => filter != null && shapesFilters.contains(filter);

/// The filter value that selects every phrase of the "Счёт" game.
const countingFilter = 'counting';

final List<CountingPart> _countingParts = buildCountingParts();

/// Every filter value that selects "Счёт" phrases: the whole set, then
/// each part (`counting-1` …).
final List<String> countingFilters = [countingFilter, for (final part in _countingParts) part.filter];

/// True if [filter] is about the "Счёт" game at all.
bool isCountingFilter(String? filter) => filter != null && countingFilters.contains(filter);

bool _matchesCountingFilter(VoiceoverTask task, String filter) {
  if (!task.outputPath.startsWith(countingVoiceoverDir)) return false;
  if (filter == countingFilter) return true;
  final part = _countingParts.firstWhere((part) => part.filter == filter);
  return part.clips.any((clip) => task.outputPath == '$countingVoiceoverDir${clip.id}.wav');
}

/// The filter value that selects every phrase of the "Буквы" game.
const lettersFilter = 'letters';

final List<LettersPart> _lettersParts = buildLettersParts();

/// Every filter value that selects "Буквы" phrases: the whole set, then
/// each part (`letters-1` …).
final List<String> lettersFilters = [lettersFilter, for (final part in _lettersParts) part.filter];

/// True if [filter] is about the "Буквы" game at all.
bool isLettersFilter(String? filter) => filter != null && lettersFilters.contains(filter);

bool _matchesLettersFilter(VoiceoverTask task, String filter) {
  if (!task.outputPath.startsWith(lettersVoiceoverDir)) return false;
  if (filter == lettersFilter) return true;
  final part = _lettersParts.firstWhere((part) => part.filter == filter);
  return part.clips.any((clip) => task.outputPath == '$lettersVoiceoverDir${clip.id}.wav');
}

/// True if [filter] selects the phrases of one of the games rather than a
/// scene's words — they are levelled and split like sentences.
bool isGamePhrasesFilter(String? filter) => isMonstersFilter(filter) || isShapesFilter(filter) || isCountingFilter(filter) || isLettersFilter(filter);

/// The silence that separates two phrases in a recording of the game part
/// [filter] selects (see [monstersPhraseGapMsFor]).
double gamePhraseGapMsFor(String filter) {
  if (isMonstersFilter(filter)) return monstersPhraseGapMsFor(filter);
  // Letter sounds and single words: no pause inside any of them.
  if (isLettersFilter(filter)) return monstersShortPhraseGapMs;
  final clips = isCountingFilter(filter)
      ? (filter == countingFilter
          ? _countingParts.expand((part) => part.clips)
          : _countingParts.firstWhere((part) => part.filter == filter).clips)
      : filter == shapesFilter
          ? _shapesParts.expand((part) => part.clips)
          : _shapesParts.firstWhere((part) => part.filter == filter).clips;
  return clips.any((clip) => _hasInnerPause(clip.text)) ? monstersPhraseGapMs : monstersShortPhraseGapMs;
}

bool _matchesShapesFilter(VoiceoverTask task, String filter) {
  if (!task.outputPath.startsWith(shapesVoiceoverDir)) return false;
  if (filter == shapesFilter) return true;
  final part = _shapesParts.firstWhere((part) => part.filter == filter);
  return part.clips.any((clip) => task.outputPath == '$shapesVoiceoverDir${clip.id}.wav');
}

/// True if [task] belongs to the requested recording session. `null`
/// matches everything; `'system'` matches only the system phrases (not the
/// parents menu's); `'parents'` matches only the parents menu's phrase;
/// `'monsters'` and its parts `'monsters-1'`… match the "Монстрики" game's
/// phrases; any scene id matches only that scene's objects.
bool taskMatchesFilter(VoiceoverTask task, String? sceneFilter) {
  if (sceneFilter == null) return true;
  if (sceneFilter == 'system') {
    return task.outputPath.startsWith('assets/audio/system/') && !_isParentsTask(task);
  }
  if (sceneFilter == parentsFilter) return _isParentsTask(task);
  if (isMonstersFilter(sceneFilter)) return _matchesMonstersFilter(task, sceneFilter);
  if (isShapesFilter(sceneFilter)) return _matchesShapesFilter(task, sceneFilter);
  if (isCountingFilter(sceneFilter)) return _matchesCountingFilter(task, sceneFilter);
  if (isLettersFilter(sceneFilter)) return _matchesLettersFilter(task, sceneFilter);
  return task.outputPath.startsWith('assets/demo_content/$sceneFilter/');
}

/// True if [filter] is a value `taskMatchesFilter` can actually match
/// against: `null` (everything), `'system'`, `'parents'`, one of
/// [monstersFilters], or a real scene id. Guards against a typo'd/mis-cased
/// scene filter silently matching nothing and being reported as "already
/// fully recorded".
bool isValidSceneFilter(String? filter) {
  if (filter == null || filter == 'system' || filter == parentsFilter || isGamePhrasesFilter(filter)) return true;
  return scenes.any((s) => s.id == filter);
}

bool _isUnrecordedAt(String path) => isUnrecorded(File(path));

/// The ordered queue of tasks still needing a real recording: [tasks]
/// (normally `buildVoiceoverTasks()`) filtered by scene/system and by
/// whether their output file is still an unrecorded placeholder.
/// [isUnrecordedAt] defaults to a real filesystem check; tests inject a
/// fake to stay off disk.
List<VoiceoverTask> buildRecordingQueue(
  List<VoiceoverTask> tasks, {
  String? sceneFilter,
  bool Function(String path) isUnrecordedAt = _isUnrecordedAt,
}) {
  return tasks
      .where((t) => taskMatchesFilter(t, sceneFilter))
      .where((t) => isUnrecordedAt(t.outputPath))
      .toList();
}
