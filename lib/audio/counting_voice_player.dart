import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

import '../domain/voice/voice_line.dart';
import 'clip_line_player.dart';
import 'counting_voice.dart';

/// Where live recordings of the phrases go, one `.wav` per clip. Until a
/// phrase is recorded, its computer-voice stand-in from
/// [countingSynthVoiceDir] is played.
const countingRecordedVoiceDir = 'assets/audio/counting';

/// The computer-voice stand-ins, made by `tool/generate_counting_tts.dart`.
const countingSynthVoiceDir = 'assets/audio/counting_tts';

/// Plays the phrases and sounds of the "Счёт" game.
class CountingVoicePlayer implements CountingVoice {
  CountingVoicePlayer({AssetBundle? bundle, AudioPlayer Function() playerFactory = AudioPlayer.new})
      : _lines = ClipLinePlayer(
          recordedDir: countingRecordedVoiceDir,
          synthDir: countingSynthVoiceDir,
          bundled: listBundledAssets(bundle ?? rootBundle),
          playerFactory: playerFactory,
        ),
        _sfx = SfxPlayer(playerFactory: playerFactory);

  final ClipLinePlayer _lines;
  final SfxPlayer _sfx;

  @override
  Future<void> say(VoiceLine line) => _lines.say(line);

  @override
  void playSfx(CountingSfx sfx) => _sfx.play(sfx.fileName);

  @override
  void stop() => _lines.stop();

  @override
  void dispose() {
    _lines.dispose();
    _sfx.dispose();
  }
}
