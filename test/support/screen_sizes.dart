import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

/// Screen sizes in logical points, as the tests use them (pixel ratio 1).
const phoneScreen = Size(393, 852);
const ipadMiniScreen = Size(744, 1133);
const ipad11Screen = Size(834, 1194);
const ipad13Screen = Size(1032, 1376);

/// Not a size the app runs at today — iPad is locked to portrait. It stands
/// for "any window": once the iOS 27 SDK stops honouring
/// UIRequiresFullScreen, the system may hand the app a wide window.
const landscapeWindow = Size(1376, 1032);

/// The sizes every screen must lay out on without overflowing.
const tabletWindowSizes = [ipadMiniScreen, ipad13Screen, landscapeWindow];

/// Gives the test a screen of [size] points and puts the default back after.
void useScreenSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

String describeSize(Size size) => '${size.width.toInt()}×${size.height.toInt()}';
