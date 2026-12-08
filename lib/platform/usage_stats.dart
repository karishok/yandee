import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

import 'external_links.dart';

/// Anonymous usage counters: how many times each game was opened and what
/// was tapped, day by day — «зоопарк открыли 12 раз, слона тапнули 40».
///
/// Only counters are kept. No names, no device or advertising identifiers,
/// no install id, nothing that tells one family from another. Once a day
/// has ended, its counters are sent to our own server (yandee-app.ru) the
/// next time the app is opened with internet, then deleted from the device.
/// Without internet nothing changes: the counters wait, at most
/// [UsageStatsPolicy.keepDays] days. A parent can turn this off in the
/// parents menu; then the counters are deleted and nothing is counted.
///
/// Event names are dotted lowercase words, area first (see
/// docs/usage_stats.md): `scene.zoo.open`, `scene.zoo.tap.elephant`,
/// `colors.feed.banana.ok`, `shapes.done.train`.
@immutable
class UsageStatsState {
  const UsageStatsState({this.enabled = true, this.days = const {}});

  factory UsageStatsState.fromJson(Map<String, Object?> json) {
    final days = <String, Map<String, int>>{};
    final raw = json['days'];
    if (raw is Map) {
      raw.forEach((day, counts) {
        if (day is String && counts is Map) {
          days[day] = {
            for (final entry in counts.entries)
              if (entry.key is String && entry.value is num) entry.key as String: (entry.value as num).toInt(),
          };
        }
      });
    }
    return UsageStatsState(enabled: json['enabled'] as bool? ?? true, days: days);
  }

  /// Whether the parent allows counting (on unless turned off).
  final bool enabled;

  /// Counters by local day (`yyyy-mm-dd`), then by event name.
  final Map<String, Map<String, int>> days;

  Map<String, Object?> toJson() => {'enabled': enabled, 'days': days};
}

abstract final class UsageStatsPolicy {
  /// Counters older than this are dropped unsent.
  static const keepDays = 30;

  /// The longest event name kept; longer ones are ignored.
  static const maxEventLength = 80;

  static final _eventName = RegExp(r'^[a-z0-9_]+(\.[a-z0-9_-]+)*$');

  /// Whether [event] is a well-formed event name.
  static bool isValidEvent(String event) => event.length <= maxEventLength && _eventName.hasMatch(event);

  /// [raw] made fit for one part of an event name: `whoSays` → `who_says`,
  /// anything else odd → `_`.
  static String part(String raw) => raw
      .replaceAllMapped(RegExp('[A-Z]'), (m) => '_${m[0]!.toLowerCase()}')
      .replaceAll(RegExp('[^a-z0-9_-]'), '_');

  /// The day key for [now], local time.
  static String dayKey(DateTime now) =>
      '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

  /// Days that have ended and can be sent: before today, within [keepDays].
  /// Today's are kept back so each device reports each day exactly once —
  /// the server counts how many devices played on a day from that.
  static Map<String, Map<String, int>> sendable(UsageStatsState state, DateTime now) {
    final today = dayKey(now);
    final oldest = dayKey(now.subtract(const Duration(days: keepDays)));
    return {
      for (final entry in state.days.entries)
        if (entry.key.compareTo(today) < 0 && entry.key.compareTo(oldest) >= 0 && entry.value.isNotEmpty)
          entry.key: entry.value,
    };
  }
}

/// Where [UsageStatsState] is kept.
abstract class UsageStatsStorage {
  Future<UsageStatsState> read();
  Future<void> write(UsageStatsState state);
}

/// A small JSON file in the app's private support folder.
class FileUsageStatsStorage implements UsageStatsStorage {
  const FileUsageStatsStorage({this.directory = getApplicationSupportDirectory});

  final Future<Directory> Function() directory;

  Future<File> _file() async => File('${(await directory()).path}/usage_stats.json');

  @override
  Future<UsageStatsState> read() async {
    try {
      final file = await _file();
      if (!await file.exists()) return const UsageStatsState();
      return UsageStatsState.fromJson(jsonDecode(await file.readAsString()) as Map<String, Object?>);
    } catch (_) {
      return const UsageStatsState();
    }
  }

  @override
  Future<void> write(UsageStatsState state) async {
    final file = await _file();
    await file.parent.create(recursive: true);
    await file.writeAsString(jsonEncode(state.toJson()));
  }
}

/// What a report says about the build, coarse enough to say nothing about
/// the family: app version, `ios`/`android`, and which store installed it.
typedef UsageReportHeader = ({String app, String platform, String store});

/// Sends one report; true if the server took it.
typedef UsageReportSender = Future<bool> Function(Map<String, Object?> report);

/// Where reports go.
final usageStatsEndpoint = Uri.parse('https://yandee-app.ru/api/stats');

Future<UsageReportHeader> readUsageReportHeader() async {
  final info = await PackageInfo.fromPlatform();
  final platform = switch (defaultTargetPlatform) {
    TargetPlatform.iOS => 'ios',
    TargetPlatform.android => 'android',
    _ => 'other',
  };
  var store = 'other';
  if (platform == 'ios') {
    store = 'appstore';
  } else if (platform == 'android') {
    final installer = await readInstallerStore();
    store = switch (installer) {
      googlePlayInstaller => 'googleplay',
      'ru.vk.store' => 'rustore',
      _ => 'other',
    };
  }
  return (app: info.version, platform: platform, store: store);
}

/// POSTs the report as JSON. Sends no cookies or identifiers of any kind.
Future<bool> postUsageReport(Map<String, Object?> report) async {
  // Only the phone builds report; desktop and web debug runs stay quiet.
  if (defaultTargetPlatform != TargetPlatform.iOS && defaultTargetPlatform != TargetPlatform.android) return false;
  if (kIsWeb) return false;
  final response = await http
      .post(usageStatsEndpoint, headers: {'Content-Type': 'application/json'}, body: jsonEncode(report))
      .timeout(const Duration(seconds: 15));
  return response.statusCode >= 200 && response.statusCode < 300;
}

/// Counts events and sends finished days. Never throws: statistics are not
/// worth a crash or a hiccup in play.
///
/// Until [start] is called (tests never call it) events are only counted
/// in memory — nothing is read, written or sent, and no timers run.
class UsageStats extends ChangeNotifier {
  UsageStats({
    UsageStatsStorage? storage,
    UsageReportSender? send,
    Future<UsageReportHeader> Function()? readHeader,
    DateTime Function()? clock,
    this.saveDelay = const Duration(seconds: 3),
  })  : _storage = storage ?? const FileUsageStatsStorage(),
        _send = send ?? postUsageReport,
        _readHeader = readHeader ?? readUsageReportHeader,
        _clock = clock ?? DateTime.now;

  /// The app's one counter.
  static final instance = UsageStats();

  final UsageStatsStorage _storage;
  final UsageReportSender _send;
  final Future<UsageReportHeader> Function() _readHeader;
  final DateTime Function() _clock;
  final Duration saveDelay;

  bool _enabled = true;
  final Map<String, Map<String, int>> _days = {};
  bool _started = false;
  bool _sending = false;
  Timer? _saveTimer;

  bool get enabled => _enabled;

  /// Counters so far, by day then event (a copy).
  Map<String, Map<String, int>> get days => {for (final e in _days.entries) e.key: Map.of(e.value)};

  /// Adds one to [event] for today.
  void count(String event) {
    try {
      if (!_enabled || !UsageStatsPolicy.isValidEvent(event)) return;
      final day = _days.putIfAbsent(UsageStatsPolicy.dayKey(_clock()), () => {});
      day[event] = (day[event] ?? 0) + 1;
      if (_started) _scheduleSave();
    } catch (_) {}
  }

  /// Call once when the app starts: loads what earlier runs counted,
  /// counts the launch, and sends the days that have ended.
  Future<void> start() async {
    if (_started) return;
    try {
      final stored = await _storage.read();
      _enabled = stored.enabled;
      stored.days.forEach((day, counts) {
        final merged = _days.putIfAbsent(day, () => {});
        counts.forEach((event, n) => merged[event] = (merged[event] ?? 0) + n);
      });
      if (!_enabled) _days.clear();
      _started = true;
      count('app.open');
      _dropOld();
      await save();
      await sendFinishedDays();
    } catch (_) {
      _started = true;
    }
  }

  /// Turns counting on or off (the parents menu). Off deletes every
  /// counter not yet sent.
  Future<void> setEnabled(bool value) async {
    _enabled = value;
    if (!value) _days.clear();
    notifyListeners();
    try {
      await save();
    } catch (_) {}
  }

  /// Writes the counters to the device now.
  Future<void> save() async {
    _saveTimer?.cancel();
    _saveTimer = null;
    if (!_started) return;
    await _storage.write(UsageStatsState(enabled: _enabled, days: days));
  }

  /// Sends the days that have ended, if allowed; deletes them once the
  /// server has them. Failure (no internet, server down) leaves them for
  /// the next launch.
  Future<void> sendFinishedDays() async {
    if (!_enabled || _sending) return;
    final ready = UsageStatsPolicy.sendable(UsageStatsState(days: _days), _clock());
    if (ready.isEmpty) return;
    _sending = true;
    try {
      final header = await _readHeader();
      final ok = await _send({
        'v': 1,
        'app': header.app,
        'platform': header.platform,
        'store': header.store,
        'days': ready,
      });
      if (ok) {
        ready.keys.forEach(_days.remove);
        await save();
      }
    } catch (_) {
      // No internet or no server: try again next launch.
    } finally {
      _sending = false;
    }
  }

  void _dropOld() {
    final oldest = UsageStatsPolicy.dayKey(_clock().subtract(const Duration(days: UsageStatsPolicy.keepDays)));
    _days.removeWhere((day, _) => day.compareTo(oldest) < 0);
  }

  void _scheduleSave() {
    if (_saveTimer != null) return;
    _saveTimer = Timer(saveDelay, () {
      _saveTimer = null;
      unawaited(save().catchError((_) {}));
    });
  }
}
