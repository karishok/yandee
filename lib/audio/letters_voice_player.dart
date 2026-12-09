import 'dart:async';
import 'dart:developer' as developer;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

import '../domain/letters/letters.dart';
import 'clip_line_player.dart';
import 'letters_voice.dart';

/// Where live recordings of the letters' sounds and the game's own words
/// go, one `.wav` per clip. Until one is recorded, its computer-voice
/// stand-in from [lettersSynthVoiceDir] is played.
const lettersRecordedVoiceDir = 'assets/audio/letters';

/// The stand-ins: `tool/generate_letters_tts.dart` (words, on a Mac) and
/// sounds cut from the scene recordings.
const lettersSynthVoiceDir = 'assets/audio/letters_tts';

/// Plays the "Буквы" game: its own clips through a [ClipLinePlayer], and the
/// words and sounds borrowed from the scenes straight from their files.
class LettersVoicePlayer implements LettersVoice {
  LettersVoicePlayer({AssetBundle? bundle, AudioPlayer Function() playerFactory = AudioPlayer.new})
      : _clips = ClipLinePlayer(
          recordedDir: lettersRecordedVoiceDir,
          synthDir: lettersSynthVoiceDir,
          bundled: listBundledAssets(bundle ?? rootBundle),
          playerFactory: playerFactory,
        ),
        _playerFactory = playerFactory;

  final ClipLinePlayer _clips;
  final AudioPlayer Function() _playerFactory;
  AudioPlayer? _direct;
  Completer<void>? _directDone;
  bool _disposed = false;

  @override
  Future<void> sayLetter(Letter letter) => _sayClip(letter.sound);

  @override
  Future<void> sayWord(LetterWord word) =>
      word.clip != null ? _sayClip(word.clip!) : _playAsset(word.voiceAsset!);

  @override
  Future<void> sayPicture(LetterWord word) =>
      word.soundAsset != null ? _playAsset(word.soundAsset!) : sayWord(word);

  @override
  Future<void> sayWhere() => _playAsset('assets/audio/system/find_intro.wav');

  @override
  Future<void> sayTryAgain() => _playAsset('assets/audio/system/wrong_hint.wav');

  Future<void> _sayClip(VoiceClip clip) {
    stop();
    return _clips.say(VoiceLine([clip]));
  }

  Future<void> _playAsset(String asset) async {
    stop();
    if (_disposed) return;
    final player = _playerFactory();
    final done = Completer<void>();
    _direct = player;
    _directDone = done;
    final sub = player.onPlayerComplete.listen((_) {
      if (!done.isCompleted) done.complete();
    });
    try {
      await player.play(AssetSource(asset.substring('assets/'.length)));
      await done.future.timeout(const Duration(seconds: 8), onTimeout: () {});
    } catch (error, stackTrace) {
      developer.log('Letters playback failed', name: 'LettersVoicePlayer', error: error, stackTrace: stackTrace);
    } finally {
      await sub.cancel();
      if (identical(_direct, player)) {
        _direct = null;
        _directDone = null;
      }
      unawaited(player.dispose().catchError((Object _) {}));
    }
  }

  @override
  void stop() {
    _clips.stop();
    final player = _direct;
    _direct = null;
    final done = _directDone;
    _directDone = null;
    if (done != null && !done.isCompleted) done.complete();
    if (player != null) unawaited(player.stop().catchError((Object _) {}));
  }

  @override
  void dispose() {
    stop();
    _disposed = true;
    _clips.dispose();
  }
}
