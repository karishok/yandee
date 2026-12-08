import 'package:flutter_test/flutter_test.dart';
import 'package:yandee/platform/usage_stats.dart';

class _MemoryStorage implements UsageStatsStorage {
  _MemoryStorage([this.state = const UsageStatsState()]);

  UsageStatsState state;

  @override
  Future<UsageStatsState> read() async => state;

  @override
  Future<void> write(UsageStatsState next) async => state = next;
}

void main() {
  const header = (app: '1.5.0', platform: 'ios', store: 'appstore');

  group('UsageStatsPolicy', () {
    test('accepts dotted lowercase names only', () {
      expect(UsageStatsPolicy.isValidEvent('scene.zoo.tap.elephant'), isTrue);
      expect(UsageStatsPolicy.isValidEvent('colors.feed.orange_fruit.ok'), isTrue);
      expect(UsageStatsPolicy.isValidEvent('Scene.zoo'), isFalse);
      expect(UsageStatsPolicy.isValidEvent('scene zoo'), isFalse);
      expect(UsageStatsPolicy.isValidEvent('a' * 81), isFalse);
    });

    test('part() turns code names into event parts', () {
      expect(UsageStatsPolicy.part('whoSays'), 'who_says');
      expect(UsageStatsPolicy.part('traffic light'), 'traffic_light');
    });

    test('only finished days within the keep window are sendable', () {
      final state = UsageStatsState(days: {
        '2026-12-09': {'app.open': 1},
        '2026-12-08': {'app.open': 2},
        '2026-10-01': {'app.open': 3},
      });
      expect(UsageStatsPolicy.sendable(state, DateTime(2026, 12, 9, 10)).keys, ['2026-12-08']);
    });
  });

  group('UsageStats', () {
    test('before start() it only counts in memory', () async {
      final storage = _MemoryStorage();
      final stats = UsageStats(storage: storage, clock: () => DateTime(2026, 12, 9), send: (_) async => true);
      stats.count('scene.zoo.open');
      stats.count('scene.zoo.open');
      stats.count('bad name');
      expect(stats.days, {
        '2026-12-09': {'scene.zoo.open': 2},
      });
      expect(storage.state.days, isEmpty);
    });

    test('start() counts the launch, sends finished days and forgets them once sent', () async {
      final storage = _MemoryStorage(UsageStatsState(days: {
        '2026-12-08': {'scene.zoo.open': 4, 'scene.zoo.tap.elephant': 9},
      }));
      final sent = <Map<String, Object?>>[];
      final stats = UsageStats(
        storage: storage,
        clock: () => DateTime(2026, 12, 9, 8),
        readHeader: () async => header,
        send: (report) async {
          sent.add(report);
          return true;
        },
      );
      await stats.start();
      expect(sent, [
        {
          'v': 1,
          'app': '1.5.0',
          'platform': 'ios',
          'store': 'appstore',
          'days': {
            '2026-12-08': {'scene.zoo.open': 4, 'scene.zoo.tap.elephant': 9},
          },
        },
      ]);
      expect(storage.state.days, {
        '2026-12-09': {'app.open': 1},
      });
    });

    test('keeps the days when sending fails (offline)', () async {
      final storage = _MemoryStorage(UsageStatsState(days: {
        '2026-12-08': {'app.open': 1},
      }));
      final stats = UsageStats(
        storage: storage,
        clock: () => DateTime(2026, 12, 9),
        readHeader: () async => header,
        send: (_) async => throw Exception('no internet'),
      );
      await stats.start();
      expect(storage.state.days.keys, containsAll(['2026-12-08', '2026-12-09']));
    });

    test('turning it off deletes the counters and stops counting', () async {
      final storage = _MemoryStorage(UsageStatsState(days: {
        '2026-12-09': {'app.open': 1},
      }));
      final stats = UsageStats(
        storage: storage,
        clock: () => DateTime(2026, 12, 9),
        readHeader: () async => header,
        send: (_) async => true,
      );
      await stats.start();
      await stats.setEnabled(false);
      stats.count('scene.zoo.open');
      await stats.save();
      expect(storage.state.enabled, isFalse);
      expect(storage.state.days, isEmpty);
    });

    test('sends nothing when turned off', () async {
      var sends = 0;
      final stats = UsageStats(
        storage: _MemoryStorage(UsageStatsState(enabled: false, days: {
          '2026-12-08': {'app.open': 1},
        })),
        clock: () => DateTime(2026, 12, 9),
        readHeader: () async => header,
        send: (_) async {
          sends++;
          return true;
        },
      );
      await stats.start();
      expect(sends, 0);
      expect(stats.days, isEmpty);
    });
  });
}
