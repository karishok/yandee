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

/// Plays the words of the "Противоположности" game and its one sound.
class OppositesVoicePlayer implements OppositesVoice {
  OppositesVoicePlayer({AssetBundle? bundle, AudioPlayer Function() playerFactory = AudioPlayer.new})
      : _lines = ClipLinePlayer(
          recordedDir: oppositesRecordedVoiceDir,
          synthDir: oppositesSynthVoiceDir,
          bundled: listBundledAssets(bundle ?? rootBundle),
          playerFactory: playerFactory,
        ),
        _sfx = SfxPlayer(playerFactory: playerFactory);

  final ClipLinePlayer _lines;
  final SfxPlayer _sfx;

  @override
  Future<void> say(VoiceLine line) => _lines.say(line);

  @override
  void playPop() => _sfx.play('monster_pop');

  @override
  void stop() => _lines.stop();

  @override
  void dispose() {
    _lines.dispose();
    _sfx.dispose();
  }
}
