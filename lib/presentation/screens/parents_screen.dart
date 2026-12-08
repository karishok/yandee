import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../domain/say_it_setting.dart';
import '../../platform/external_links.dart';
import '../../platform/review_prompt.dart';
import '../widgets/max_width_body.dart';
import '../widgets/play_timer_scope.dart';
import 'about_screen.dart';
import 'guided_access_screen.dart';

/// The parents menu, behind the parental gate: the play timer, locking the
/// device into Yandee, writing to us, rating the app, and About.
class ParentsScreen extends StatelessWidget {
  const ParentsScreen({
    super.key,
    this.openLink,
    this.readVersion,
    this.readInstaller,
    this.platform,
    this.reviewPrompter,
    this.sayItSetting,
  });

  /// The «Скажи сам» trial switch; defaults to [SayItSetting.instance].
  final SayItSetting? sayItSetting;

  final LinkOpener? openLink;
  final AppVersionReader? readVersion;

  /// Which store installed the build: an Android build from Google Play is
  /// rated there, not on RuStore.
  final InstallerStoreReader? readInstaller;

  /// Which store «Оценить» opens; defaults to the device's platform.
  final TargetPlatform? platform;

  /// Told when the parent opens the store page themselves, so the rating
  /// sheet doesn't follow on leaving the menu. Defaults to
  /// [ReviewPrompter.instance].
  final ReviewPrompter? reviewPrompter;

  LinkOpener get _openLink => openLink ?? openExternalLink;

  Future<void> _writeToUs(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    String version;
    try {
      version = await (readVersion ?? readAppVersion)();
    } catch (_) {
      version = '';
    }
    final opened = await _openLink(feedbackMailUri(version));
    if (!opened) {
      messenger.showSnackBar(const SnackBar(content: Text('Не удалось открыть почту. Напишите на $feedbackEmail')));
    }
  }

  Future<void> _rate(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    String? installer;
    try {
      installer = await (readInstaller ?? readInstallerStore)();
    } catch (_) {
      installer = null;
    }
    final opened = await _openLink(storeReviewUri(platform ?? defaultTargetPlatform, installerStore: installer));
    if (!opened) {
      messenger.showSnackBar(const SnackBar(content: Text('Не удалось открыть магазин')));
      return;
    }
    await (reviewPrompter ?? ReviewPrompter.instance).markAsked();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Для родителей')),
      body: MaxWidthBody(
        child: ListView(
          children: [
            const _PlayTimerSection(),
            const Divider(),
            ListTile(
              key: const ValueKey('settings_guided_access_tile'),
              leading: const Icon(Icons.lock_outline),
              title: const Text('Блокировка на одном приложении'),
              subtitle: const Text('Чтобы ребёнок не мог случайно выйти из Yandee'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const GuidedAccessScreen()),
              ),
            ),
            ListTile(
              key: const ValueKey('parents_feedback_tile'),
              leading: const Icon(Icons.mail_outline),
              title: const Text('Написать нам'),
              subtitle: const Text('Вопросы, идеи и пожелания'),
              onTap: () => _writeToUs(context),
            ),
            ListTile(
              key: const ValueKey('parents_rate_tile'),
              leading: const Icon(Icons.star_outline),
              title: const Text('Оценить Yandee'),
              subtitle: const Text('Отзыв в магазине очень нам поможет'),
              onTap: () => _rate(context),
            ),
            ListTile(
              key: const ValueKey('parents_about_tile'),
              leading: const Icon(Icons.info_outline),
              title: const Text('О приложении'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => AboutScreen(openLink: openLink, readVersion: readVersion)),
              ),
            ),
            const Divider(),
            _SayItTile(setting: sayItSetting ?? SayItSetting.instance),
          ],
        ),
      ),
    );
  }
}

/// «Таймер игры»: off, or 10/15/20/30 minutes from now, and what's left.
class _PlayTimerSection extends StatelessWidget {
  const _PlayTimerSection();

  static const _minutes = [0, 10, 15, 20, 30];

  @override
  Widget build(BuildContext context) {
    final timer = PlayTimerProvider.of(context);
    final selected = timer.isRunning ? timer.limit!.inMinutes : 0;
    final minutesLeft = (timer.remaining.inSeconds + 59) ~/ 60;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ListTile(
          leading: Icon(Icons.timer_outlined),
          title: Text('Таймер игры'),
          subtitle: Text('Когда время выйдет, игра мягко остановится'),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in _minutes)
                ChoiceChip(
                  key: ValueKey('play_timer_$m'),
                  label: Text(m == 0 ? 'Выкл' : '$m мин'),
                  selected: selected == m,
                  onSelected: (_) => m == 0 ? timer.stop() : timer.start(Duration(minutes: m)),
                ),
            ],
          ),
        ),
        if (timer.isRunning)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text('Осталось $minutesLeft мин', key: const ValueKey('play_timer_remaining')),
          ),
      ],
    );
  }
}

/// The «Скажи сам» trial: after a name, the game waits for the child to
/// say the word.
class _SayItTile extends StatelessWidget {
  const _SayItTile({required this.setting});

  final SayItSetting setting;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: setting,
      builder: (context, on, _) => SwitchListTile(
        key: const ValueKey('parents_say_it_switch'),
        secondary: const Icon(Icons.record_voice_over_outlined),
        title: const Text('«Скажи сам» (проба)'),
        subtitle: const Text('В «Исследовать» после слова игра ждёт 4 секунды, чтобы малыш повторил сам'),
        value: on,
        onChanged: setting.set,
      ),
    );
  }
}
