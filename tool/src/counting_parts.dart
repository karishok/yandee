import 'package:yandee/domain/counting/counting.dart';

/// One sitting's worth of "Счёт" phrases (at most ten), read in this order
/// into one recording and cut apart by
/// `tool/slice_voiceover.dart counting-<number>`.
class CountingPart {
  const CountingPart(this.number, this.title, this.clips);

  final int number;
  final String title;
  final List<VoiceClip> clips;

  String get filter => 'counting-$number';
}

/// The number words first, then the treats two by two: «Одно яблоко!» …
/// «Пять яблок!», then the next treat — ten phrases to a part.
List<CountingPart> buildCountingParts() {
  final words = <VoiceClip>{
    for (var n = 1; n <= maxCount; n++)
      for (final gender in Gender.values) CountingPhrases.count(n, gender),
  }.toList();
  final parts = [CountingPart(1, 'Счёт', words)];
  for (var i = 0; i < countingTreats.length; i += 2) {
    final pair = countingTreats.skip(i).take(2).toList();
    parts.add(CountingPart(
      parts.length + 1,
      pair.map((t) => t.one[0].toUpperCase() + t.one.substring(1)).join(' и '),
      [
        for (final treat in pair)
          for (var n = 1; n <= maxCount; n++) CountingPhrases.amount(treat, n),
      ],
    ));
  }
  return parts;
}
