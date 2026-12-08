import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yandee/platform/device_orientations.dart';

void main() {
  test('iOS allows portrait both ways up, so an iPad on a table works from either side', () {
    expect(
      preferredOrientationsFor(TargetPlatform.iOS),
      [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown],
    );
  });

  test('every other platform stays upright only', () {
    for (final platform in TargetPlatform.values.where((p) => p != TargetPlatform.iOS)) {
      expect(preferredOrientationsFor(platform), [DeviceOrientation.portraitUp], reason: '$platform');
    }
  });
}
