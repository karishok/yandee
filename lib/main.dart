import 'dart:async' show unawaited;

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'data/content_repository.dart';
import 'data/demo_content_seeder.dart';
import 'platform/review_prompt.dart';
import 'platform/usage_stats.dart';
import 'platform/device_orientations.dart';
import 'presentation/screens/scene_list_screen.dart';
import 'presentation/widgets/play_timer_scope.dart';

/// The app's navigator, so the play timer — which sits above it — can put
/// the rest screen on top of whatever is open.
final _navigatorKey = GlobalKey<NavigatorState>();

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // The app is portrait only (see the fixed portrait illustration/chrome
  // layout in SceneScreen) — a young child rotating the device shouldn't
  // spin the whole UI. Locking here (rather than only via platform
  // manifests) also covers desktop/web debug runs. On iPad the lock only
  // holds because Info.plist sets UIRequiresFullScreen.
  unawaited(SystemChrome.setPreferredOrientations(preferredOrientationsFor(defaultTargetPlatform)));
  runApp(const YandeeApp());
}

class YandeeApp extends StatelessWidget {
  const YandeeApp({super.key});

  @override
  Widget build(BuildContext context) {
    final contentRepository = ContentRepository.local(
      cacheRootProvider: getApplicationDocumentsDirectory,
    );
    return MaterialApp(
      title: 'Yandee',
      // Debug-only ribbon; off so simulator runs give clean store screenshots.
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(),
      navigatorKey: _navigatorKey,
      builder: (context, child) => PlayTimerScope(navigatorKey: _navigatorKey, child: child!),
      home: _StartupScreen(contentRepository: contentRepository),
    );
  }
}

// One shared, rounded, generously-padded button look for the whole app —
// the default Material text-only buttons read as flat and easy to miss for
// the app's audience (young children and the parent handing them the
// device). Every ElevatedButton (the "Повторить"/"Назад" recovery actions,
// the settings screen's actions) picks this up automatically.
ThemeData _buildTheme() {
  final base = ThemeData(useMaterial3: true, colorSchemeSeed: Colors.orange);
  return base.copyWith(
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        elevation: 2,
      ),
    ),
  );
}

class _StartupScreen extends StatefulWidget {
  const _StartupScreen({required this.contentRepository});

  final ContentRepository contentRepository;

  @override
  State<_StartupScreen> createState() => _StartupScreenState();
}

class _StartupScreenState extends State<_StartupScreen> {
  late final Future<void> _seeded = _seed();

  // Writes the usage counters down when the app goes to the background,
  // where the system may end it without warning.
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onHide: () => unawaited(UsageStats.instance.save().catchError((_) {})),
  );

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _seed() async {
    // Counts the days the app is opened on, for when to ask for a rating.
    unawaited(ReviewPrompter.instance.recordPlayDay());
    // Anonymous counters: loads them, sends the days that have ended.
    unawaited(UsageStats.instance.start());
    final cacheRoot = await getApplicationDocumentsDirectory();
    await const DemoContentSeeder().seed(cacheRoot);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _seeded,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        return SceneListScreen(contentRepository: widget.contentRepository);
      },
    );
  }
}
