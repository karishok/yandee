import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

import '../domain/voice/voice_line.dart';
import 'clip_line_player.dart';
import 'opposites_voice.dart';

/// Where live recordings of the words go, one `.wav` per clip. Until a word
/// is recorded, its computer-voice stand-in from [oppositesSynthVoiceDir]
/// is played.
const oppositesRecordedVoiceDir = 'assets/audio/opposites';

/// The computer-voice stand-ins, made by `tool/generate_opposites_tts.dart`.
const oppositesSynthVoiceDir = 'assets/audio/opposites_tts';

/// The asset files to play for [line] in the "Противоположности" game.
List<String> oppositesVoiceAssets(VoiceLine line, Set<String> bundled) =>
    voiceAssets(line, bundled, recordedDir: oppositesRecordedVoiceDir, synthDir: oppositesSynthVoiceDir);

/// Plays the words and sounds of the "Противоположности" game.
class OppositesVoicePlayer implements OppositesVoice {
  OppositesVoicePlayer({AssetBundle? bundle, AudioPlayer Function() playerFactory = AudioPlayer.new})
      : _lines = ClipLinePlayer(
          recordedDir: oppositesRecordedVoiceDir,
          synthDir: oppositesSynthVoiceDir,
          bundled: listBundledAssets(bundle ?? rootBundle),
          playerFactory: playerFactory,
        ),
        _playerFactory = playerFactory;

  final ClipLinePlayer _lines;
  final AudioPlayer Function() _playerFactory;
  final Map<OppositeSound, AudioPlayer> _sounds = {};
  bool _disposed = false;

  @override
  Future<void> say(VoiceLine line) => _lines.say(line);

  @override
  void play(OppositeSound sound) {
    if (_disposed) return;
    final player = _sounds.putIfAbsent(sound, _playerFactory);
    unawaited(player.play(AssetSource(sound.asset)).catchError((Object _) {}));
  }

  @override
  void stop() => _lines.stop();

  @override
  void dispose() {
    _disposed = true;
    _lines.dispose();
    for (final player in _sounds.values) {
      unawaited(player.dispose().catchError((Object _) {}));
    }
    _sounds.clear();
  }
}
