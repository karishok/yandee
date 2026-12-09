import 'package:yandee/audio/opposites_voice.dart';
import 'package:yandee/domain/voice/voice_line.dart';

/// Records what the "Противоположности" screen asked to hear, playing nothing.
class FakeOppositesVoice implements OppositesVoice {
  /// The text of every line said, in order.
  final List<String> said = [];
  final List<OppositeSound> sounds = [];
  int stopCalls = 0;
  bool disposeCalled = false;

  @override
  Future<void> say(VoiceLine line) async => said.add(line.text);

  @override
  void play(OppositeSound sound) => sounds.add(sound);

  @override
  void stop() => stopCalls++;

  @override
  void dispose() => disposeCalled = true;
}
