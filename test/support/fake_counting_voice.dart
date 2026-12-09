import 'package:yandee/audio/counting_voice.dart';
import 'package:yandee/domain/voice/voice_line.dart';

/// Records what the "Счёт" screen asked to hear, playing nothing.
class FakeCountingVoice implements CountingVoice {
  /// The text of every line said, in order.
  final List<String> said = [];
  final List<CountingSfx> sfx = [];
  int stopCalls = 0;
  bool disposeCalled = false;

  @override
  Future<void> say(VoiceLine line) async => said.add(line.text);

  @override
  void playSfx(CountingSfx sound) => sfx.add(sound);

  @override
  void stop() => stopCalls++;

  @override
  void dispose() => disposeCalled = true;
}
