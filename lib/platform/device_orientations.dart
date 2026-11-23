import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter/services.dart' show DeviceOrientation;

/// The orientations the app asks the system for on [platform].
///
/// The app is portrait only. iOS also gets the upside-down portrait: an
/// iPad lying on a table is picked up from either side. On iPhone the
/// Info.plist lists upright portrait alone, so the system still refuses to
/// turn a phone upside down. Android stays upright only — its manifest
/// locks the activity, and asking for both here would let phones flip.
List<DeviceOrientation> preferredOrientationsFor(TargetPlatform platform) => switch (platform) {
      TargetPlatform.iOS => const [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown],
      _ => const [DeviceOrientation.portraitUp],
    };
