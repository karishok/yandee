# Поддержка iPad — план реализации

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Игра собирается для iPhone и iPad; на iPad работает в портрете, список сцен показывает 3–4 колонки, текстовые экраны не растягиваются, и ни один экран не ломается в окне любого размера.

**Architecture:** Портрет на iPad запирает ключ `UIRequiresFullScreen` в `Info.plist`; список ориентаций для Flutter выбирает функция от `TargetPlatform`. Вёрстка не узнаёт «планшет это или телефон», а считает от доступного места: сетка списка — по максимальной ширине карточки, текстовые экраны — через общий `MaxWidthBody`. Единственное место, где нужен признак планшета, — текст подсказки про «Направленный доступ».

**Tech Stack:** Flutter 3.47.5, Xcode 26.6 (SDK iOS 26). Новых зависимостей нет.

Спек: `docs/superpowers/specs/2026-11-22-ipad-support-design.md`.

## Global Constraints

- Ветка `feat/ipad-support`. Все команды — из корня репозитория.
- На iPhone и на Android поведение не меняется: 2 колонки в списке, только портрет, прежние тексты.
- На iPad — портрет и перевёрнутый портрет. Альбомной вёрстки не делаем.
- Правило для каждого экрана: в окне любой ширины и высоты нет переполнений, содержимое стоит по центру, лишнее место остаётся полями.
- Вёрстка не спрашивает «это планшет?». Исключение одно: текст шага в `GuidedAccessScreen` (короткая сторона экрана от 600 pt).
- Числа из спеки: ширина карточки списка не больше 240 pt, отступы и промежутки сетки 16; ширина текстовых экранов не больше 560 pt.
- Размеры экранов в тестах (pt, `devicePixelRatio = 1`): iPhone 393×852, iPad mini 744×1133, iPad 11″ 834×1194, iPad 13″ 1032×1376, альбомное окно 1376×1032.
- Не трогать `docs/store/listing.md` и `tool/compose_store_screenshots.py`: в них незакоммиченные правки пользователя. В коммиты добавлять файлы по именам, без `git add -A`.
- Весь интерфейс по-русски. Комментарии в коде — по-английски, как в проекте.
- Коммиты заканчиваются строкой `Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>`.

## Файлы

| Файл | Что |
|---|---|
| `lib/platform/device_orientations.dart` | новый: `preferredOrientationsFor(TargetPlatform)` |
| `lib/main.dart` | берёт ориентации из этой функции |
| `ios/Runner.xcodeproj/project.pbxproj` | `TARGETED_DEVICE_FAMILY = "1,2"` |
| `ios/Runner/Info.plist` | `UIRequiresFullScreen`, перевёрнутый портрет для iPad |
| `lib/presentation/screens/scene_list_screen.dart` | сетка по ширине карточки |
| `lib/presentation/widgets/max_width_body.dart` | новый: `MaxWidthBody` |
| `lib/presentation/screens/parents_screen.dart`, `about_screen.dart`, `guided_access_screen.dart`, `parental_gate_screen.dart`, `rest_screen.dart` | тело в `MaxWidthBody` |
| `lib/presentation/screens/guided_access_screen.dart` | «верхнюю кнопку» на планшете |
| `test/support/screen_sizes.dart` | новый: размеры экранов и `useScreenSize` |
| `test/platform/device_orientations_test.dart` | новый |
| `test/presentation/widgets/max_width_body_test.dart` | новый |
| `test/presentation/screens/*_test.dart` | тесты на размерах iPad |

---

### Task 1: Сборка для iPad и ориентации

**Files:**
- Create: `lib/platform/device_orientations.dart`
- Create: `test/platform/device_orientations_test.dart`
- Modify: `lib/main.dart:1-24`
- Modify: `ios/Runner.xcodeproj/project.pbxproj` (три строки `TARGETED_DEVICE_FAMILY = 1;`)
- Modify: `ios/Runner/Info.plist`

**Interfaces:**
- Produces: `List<DeviceOrientation> preferredOrientationsFor(TargetPlatform platform)`.

- [ ] **Step 1: Написать падающий тест**

`test/platform/device_orientations_test.dart`:

```dart
import 'package:flutter/foundation.dart';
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
```

- [ ] **Step 2: Run** `flutter test test/platform/device_orientations_test.dart` — FAIL (нет файла `device_orientations.dart`).

- [ ] **Step 3: Написать функцию**

`lib/platform/device_orientations.dart`:

```dart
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
```

- [ ] **Step 4: Run** `flutter test test/platform/device_orientations_test.dart` — PASS.

- [ ] **Step 5: Подключить в `lib/main.dart`**

Добавить импорты:

```dart
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'platform/device_orientations.dart';
```

Заменить строку с `setPreferredOrientations` и комментарий над ней:

```dart
  // The app is portrait only (see the fixed portrait illustration/chrome
  // layout in SceneScreen) — a young child rotating the device shouldn't
  // spin the whole UI. Locking here (rather than only via platform
  // manifests) also covers desktop/web debug runs. On iPad the lock only
  // holds because Info.plist sets UIRequiresFullScreen.
  unawaited(SystemChrome.setPreferredOrientations(preferredOrientationsFor(defaultTargetPlatform)));
```

- [ ] **Step 6: Включить iPad в проекте Xcode**

```bash
sed -i '' 's/TARGETED_DEVICE_FAMILY = 1;/TARGETED_DEVICE_FAMILY = "1,2";/' ios/Runner.xcodeproj/project.pbxproj
grep -c 'TARGETED_DEVICE_FAMILY = "1,2";' ios/Runner.xcodeproj/project.pbxproj
```

Expected: `3`.

- [ ] **Step 7: Править `ios/Runner/Info.plist`**

Перед `<key>UISupportedInterfaceOrientations</key>` добавить:

```xml
	<key>UIRequiresFullScreen</key>
	<true/>
```

Блок `UISupportedInterfaceOrientations~ipad` заменить на:

```xml
	<key>UISupportedInterfaceOrientations~ipad</key>
	<array>
		<string>UIInterfaceOrientationPortrait</string>
		<string>UIInterfaceOrientationPortraitUpsideDown</string>
	</array>
```

Блок `UISupportedInterfaceOrientations` (без `~ipad`) не трогать.

- [ ] **Step 8: Проверить сборку**

```bash
plutil -lint ios/Runner/Info.plist
flutter build ios --simulator --debug
plutil -p build/ios/iphonesimulator/Runner.app/Info.plist | grep -A3 UIDeviceFamily
```

Expected: `OK`; сборка проходит; в `UIDeviceFamily` значения `1` и `2`.

- [ ] **Step 9: Run** `flutter analyze` и `flutter test` — без ошибок, все тесты проходят.

- [ ] **Step 10: Commit**

```bash
git add lib/platform/device_orientations.dart test/platform/device_orientations_test.dart lib/main.dart ios/Runner.xcodeproj/project.pbxproj ios/Runner/Info.plist
git commit -m "feat(ipad): the iOS build targets iPad too, locked to portrait either way up"
```

---

### Task 2: Список сцен — колонки по ширине экрана

**Files:**
- Create: `test/support/screen_sizes.dart`
- Modify: `lib/presentation/screens/scene_list_screen.dart:83-93`
- Test: `test/presentation/screens/scene_list_screen_test.dart`

**Interfaces:**
- Produces: `useScreenSize(WidgetTester, Size)` и константы `phoneScreen`, `ipadMiniScreen`, `ipad11Screen`, `ipad13Screen`, `landscapeWindow`, `tabletWindowSizes` в `test/support/screen_sizes.dart`.

- [ ] **Step 1: Помощник размеров экрана**

`test/support/screen_sizes.dart`:

```dart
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
```

- [ ] **Step 2: Написать падающий тест**

В `test/presentation/screens/scene_list_screen_test.dart` добавить импорт `import '../../support/screen_sizes.dart';` и в конец `main()`:

```dart
  for (final (size, columns) in const [
    (phoneScreen, 2),
    (ipadMiniScreen, 3),
    (ipad11Screen, 4),
    (ipad13Screen, 4),
  ]) {
    testWidgets('lays the cards out in $columns columns on a ${describeSize(size)} screen', (tester) async {
      useScreenSize(tester, size);
      late Directory cacheRoot;

      await tester.runAsync(() async {
        cacheRoot = await Directory.systemTemp.createTemp('yandee_list_test_');
        for (var i = 0; i < 4; i++) {
          await _seedScene(cacheRoot, 'scene$i', 'Сцена $i');
        }
        final repository = ContentRepository(
          httpClient: MockClient((_) async => throw const SocketException('offline')),
          baseUrl: Uri.parse('https://example.invalid/v1/'),
          cacheRootProvider: () async => cacheRoot,
        );

        await tester.pumpWidget(MaterialApp(home: SceneListScreen(contentRepository: repository)));
        await _pumpAndSettleReal(tester);
      });
      addTearDown(() => cacheRoot.delete(recursive: true));

      await tester.pump();

      // Two games and four scenes: six cards, so the first row is full on
      // every size here.
      final cards = [
        find.byKey(const ValueKey('monsters_card')),
        find.byKey(const ValueKey('shapes_game_card')),
        for (var i = 0; i < 4; i++) find.byKey(ValueKey('scene_card_scene$i')),
      ];
      final firstRowTop = tester.getTopLeft(cards.first).dy;
      final inFirstRow = cards.where((card) => tester.getTopLeft(card).dy == firstRowTop).length;
      expect(inFirstRow, columns);
    });
  }
```

- [ ] **Step 3: Run** `flutter test test/presentation/screens/scene_list_screen_test.dart` — тест на 393×852 проходит, три теста на размерах iPad FAIL (в первом ряду 2 карточки).

- [ ] **Step 4: Заменить сетку**

В `lib/presentation/screens/scene_list_screen.dart` заменить `GridView.count(...)` в последнем `Scaffold`:

```dart
      body: GridView(
        // Columns come from the width, not from the device: two on a phone,
        // three or four on a tablet. A card is never wider than this.
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 240,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
        ),
        padding: const EdgeInsets.all(16),
        // The two games are not scenes, but they are entered the same way:
        // cards like the others, first in the grid.
        children: [_buildMonstersCard(), _buildShapesCard(), ...scenes.map(_buildCard)],
      ),
```

- [ ] **Step 5: Run** `flutter test test/presentation/screens/scene_list_screen_test.dart` — PASS, включая прежние тесты файла.

- [ ] **Step 6: Commit**

```bash
git add test/support/screen_sizes.dart lib/presentation/screens/scene_list_screen.dart test/presentation/screens/scene_list_screen_test.dart
git commit -m "feat(ipad): the scene list has as many columns as the screen is wide — 2 on a phone, 3–4 on an iPad"
```

---

### Task 3: `MaxWidthBody` и текстовые экраны

**Files:**
- Create: `lib/presentation/widgets/max_width_body.dart`
- Create: `test/presentation/widgets/max_width_body_test.dart`
- Modify: `lib/presentation/screens/parents_screen.dart:58`, `about_screen.dart:37`, `guided_access_screen.dart:68`, `parental_gate_screen.dart:85-86`, `rest_screen.dart:67-68`
- Test: `test/presentation/screens/parents_screen_test.dart`, `about_screen_test.dart`, `guided_access_screen_test.dart`, `parental_gate_screen_test.dart`, `rest_screen_test.dart`

**Interfaces:**
- Consumes: `useScreenSize`, `phoneScreen`, `ipad11Screen` из `test/support/screen_sizes.dart` (Task 2).
- Produces: `MaxWidthBody({Key? key, required Widget child})`, `MaxWidthBody.maxWidth == 560`.

- [ ] **Step 1: Написать падающий тест виджета**

`test/presentation/widgets/max_width_body_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yandee/presentation/widgets/max_width_body.dart';

import '../../support/screen_sizes.dart';

const _child = ValueKey('child');

Future<void> _pump(WidgetTester tester) => tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: MaxWidthBody(child: SizedBox.expand(key: _child))),
    ));

void main() {
  testWidgets('on a phone the child takes the whole width', (tester) async {
    useScreenSize(tester, phoneScreen);
    await _pump(tester);
    expect(tester.getSize(find.byKey(_child)).width, phoneScreen.width);
  });

  testWidgets('on a tablet the child is 560 pt wide, in the middle', (tester) async {
    useScreenSize(tester, ipad11Screen);
    await _pump(tester);
    expect(tester.getSize(find.byKey(_child)).width, 560);
    expect(tester.getTopLeft(find.byKey(_child)).dx, (ipad11Screen.width - 560) / 2);
  });

  testWidgets('the child keeps the full height', (tester) async {
    useScreenSize(tester, ipad11Screen);
    await _pump(tester);
    expect(tester.getSize(find.byKey(_child)).height, ipad11Screen.height);
  });
}
```

- [ ] **Step 2: Run** `flutter test test/presentation/widgets/max_width_body_test.dart` — FAIL (нет файла).

- [ ] **Step 3: Написать виджет**

`lib/presentation/widgets/max_width_body.dart`:

```dart
import 'package:flutter/widgets.dart';

/// Keeps a screen's text column readable on a wide screen: [child] is never
/// wider than [maxWidth] and sits in the middle. On a phone, narrower than
/// that, it changes nothing.
class MaxWidthBody extends StatelessWidget {
  const MaxWidthBody({super.key, required this.child});

  static const double maxWidth = 560;

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: maxWidth),
          child: child,
        ),
      );
}
```

- [ ] **Step 4: Run** `flutter test test/presentation/widgets/max_width_body_test.dart` — PASS.

- [ ] **Step 5: Написать падающие тесты экранов**

В каждый файл добавить `import '../../support/screen_sizes.dart';` и, где его нет, `import 'package:yandee/presentation/widgets/max_width_body.dart';`.

`parents_screen_test.dart`, в конец `main()`:

```dart
  testWidgets('on an iPad the menu is a 560 pt column, not the whole screen', (tester) async {
    useScreenSize(tester, ipad11Screen);
    await tester.pumpWidget(_Harness().build());
    expect(tester.getSize(find.byType(ListView)).width, 560);
  });
```

`about_screen_test.dart`, в конец `main()`:

```dart
  testWidgets('on an iPad the page is a 560 pt column, not the whole screen', (tester) async {
    useScreenSize(tester, ipad11Screen);
    await _pump(tester);
    expect(tester.getSize(find.byType(ListView).first).width, 560);
  });
```

`guided_access_screen_test.dart`, в конец `main()`:

```dart
  testWidgets('on an iPad the steps are a 560 pt column, not the whole screen', (tester) async {
    useScreenSize(tester, ipad11Screen);
    await tester.pumpWidget(const MaterialApp(home: GuidedAccessScreen()));
    expect(tester.getSize(find.byType(ListView)).width, 560);
  });
```

`parental_gate_screen_test.dart`, в конец `main()`:

```dart
  testWidgets('on an iPad the gate stays a narrow column and still works', (tester) async {
    useScreenSize(tester, ipad11Screen);
    final results = await _pumpHost(tester, seed: 5);
    expect(find.byType(MaxWidthBody), findsOneWidget);

    await solveParentalGate(tester);
    expect(results, [true]);
  });
```

`rest_screen_test.dart`, в конец `main()`:

```dart
  testWidgets('on an iPad the rest screen keeps its content in the middle column', (tester) async {
    useScreenSize(tester, ipad11Screen);
    await tester.pumpWidget(MaterialApp(home: RestScreen(playPhrase: () async {})));
    expect(find.byType(MaxWidthBody), findsOneWidget);
    expect(tester.getCenter(find.text('Пора отдохнуть!')).dx, ipad11Screen.width / 2);
  });
```

- [ ] **Step 6: Run** `flutter test test/presentation/screens/parents_screen_test.dart test/presentation/screens/about_screen_test.dart test/presentation/screens/guided_access_screen_test.dart test/presentation/screens/parental_gate_screen_test.dart test/presentation/screens/rest_screen_test.dart` — пять новых тестов FAIL (ширина 834 вместо 560; `MaxWidthBody` не найден).

- [ ] **Step 7: Обернуть тела экранов**

В каждом из пяти файлов добавить `import '../widgets/max_width_body.dart';`.

`parents_screen.dart`, `about_screen.dart`, `guided_access_screen.dart` — `body: ListView(` становится:

```dart
      body: MaxWidthBody(
        child: ListView(
          // …the same children and padding as before…
        ),
      ),
```

Содержимое `ListView` не меняется, только вкладывается на уровень глубже.

`parental_gate_screen.dart` — `SafeArea` оборачивает `MaxWidthBody`, а тот прежний `Padding`:

```dart
      body: SafeArea(
        child: MaxWidthBody(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              // …the same children as before…
            ),
          ),
        ),
      ),
```

`rest_screen.dart` — `SafeArea` оборачивает `MaxWidthBody`, а тот прежний `Column`:

```dart
        body: SafeArea(
          child: MaxWidthBody(
            child: Column(
              // …the same children as before…
            ),
          ),
        ),
```

- [ ] **Step 8: Run** команду из Step 6 — PASS, включая прежние тесты этих файлов. Отступы вложенного кода поправить вручную, в стиле соседних строк: в проекте ширина строки формата не задана, а файлы написаны шире 80 знаков, поэтому `dart format` на весь файл не запускать — он перепишет строки, которых правка не касалась.

- [ ] **Step 9: Commit**

```bash
git add lib/presentation/widgets/max_width_body.dart test/presentation/widgets/max_width_body_test.dart lib/presentation/screens/parents_screen.dart lib/presentation/screens/about_screen.dart lib/presentation/screens/guided_access_screen.dart lib/presentation/screens/parental_gate_screen.dart lib/presentation/screens/rest_screen.dart test/presentation/screens/parents_screen_test.dart test/presentation/screens/about_screen_test.dart test/presentation/screens/guided_access_screen_test.dart test/presentation/screens/parental_gate_screen_test.dart test/presentation/screens/rest_screen_test.dart
git commit -m "feat(ipad): the parents menu, about, app-lock steps, gate and rest screen stay a 560 pt column on a wide screen"
```

---

### Task 4: Подсказка про «Направленный доступ» на iPad

**Files:**
- Modify: `lib/presentation/screens/guided_access_screen.dart:6-12,63`
- Test: `test/presentation/screens/guided_access_screen_test.dart`

**Interfaces:**
- Consumes: `useScreenSize`, `phoneScreen`, `ipad11Screen` (Task 2).

- [ ] **Step 1: Написать падающие тесты**

В конец `main()` в `guided_access_screen_test.dart`:

```dart
  // The override is reset in a finally, not a tearDown — see the note at
  // the top of this file.
  testWidgets('on an iPhone the triple click is on the side button', (tester) async {
    useScreenSize(tester, phoneScreen);
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      await tester.pumpWidget(const MaterialApp(home: GuidedAccessScreen()));
      expect(find.textContaining('боковую кнопку'), findsOneWidget);
      expect(find.textContaining('верхнюю кнопку'), findsNothing);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('on an iPad the triple click is on the top button', (tester) async {
    useScreenSize(tester, ipad11Screen);
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      await tester.pumpWidget(const MaterialApp(home: GuidedAccessScreen()));
      expect(find.textContaining('верхнюю кнопку'), findsOneWidget);
      expect(find.textContaining('боковую кнопку'), findsNothing);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
```

- [ ] **Step 2: Run** `flutter test test/presentation/screens/guided_access_screen_test.dart` — тест iPad FAIL («боковую кнопку» вместо «верхнюю»).

- [ ] **Step 3: Сделать шаги зависящими от устройства**

В `guided_access_screen.dart` заменить константу `_iosSteps` функцией:

```dart
/// The Guided Access steps. An iPad has its power button on the top edge,
/// an iPhone on the side — the only difference between the two.
List<String> _iosSteps({required bool tablet}) => [
      'Настройки → Универсальный доступ → Направленный доступ — включите переключатель.',
      'Там же нажмите «Код-пароль» и задайте код (он понадобится, чтобы потом выйти из режима).',
      'Вернитесь в Yandee и откройте нужную сцену.',
      'Быстро нажмите три раза ${tablet ? 'верхнюю' : 'боковую'} кнопку (или кнопку «Домой» на моделях с ней).',
      'Нажмите «Начать» в углу экрана — готово, ребёнок больше не сможет случайно выйти из приложения.',
    ];
```

В `build` заменить строку `final steps = …`:

```dart
    // 600 pt on the short side is the usual phone/tablet line. This is the
    // one place the app asks which it is: the text names a hardware button.
    final tablet = MediaQuery.sizeOf(context).shortestSide >= 600;
    final steps = _isApple ? _iosSteps(tablet: tablet) : _androidSteps;
```

- [ ] **Step 4: Run** `flutter test test/presentation/screens/guided_access_screen_test.dart` — PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/presentation/screens/guided_access_screen.dart test/presentation/screens/guided_access_screen_test.dart
git commit -m "feat(ipad): the app-lock steps name the top button on an iPad"
```

---

### Task 5: Каждый экран выдерживает окно любого размера

Тесты здесь могут пройти сразу — сцены и игры уже считают вёрстку от доступного места. Тогда задача закрепляет это поведение. Если тест падает, это найденная ошибка вёрстки: её и чиним.

**Files:**
- Test: все девять файлов в `test/presentation/screens/`
- Modify (только если тест упал): соответствующий экран в `lib/presentation/screens/`

**Interfaces:**
- Consumes: `useScreenSize`, `tabletWindowSizes`, `describeSize` (Task 2).

- [ ] **Step 1: Дать помощникам игр параметр размера**

`monsters_screen_test.dart` — в `_startGame` заменить три строки с `tester.view` и подпись:

```dart
Future<_Harness> _startGame(WidgetTester tester, {int seed = 1, Size size = const Size(390, 844)}) async {
  // A phone held upright by default, as the app is locked to.
  useScreenSize(tester, size);
```

`shapes_screen_test.dart` — то же в `_start`:

```dart
Future<_Harness> _start(WidgetTester tester,
    {int seed = 1, List<ShapePicture>? pictures, Size size = const Size(390, 844)}) async {
  useScreenSize(tester, size);
```

В оба файла добавить `import '../../support/screen_sizes.dart';`.

- [ ] **Step 2: Добавить тесты размеров**

Переполнение Flutter сообщает как исключение, поэтому `expect(tester.takeException(), isNull)` ловит и его, и любую другую ошибку построения.

`monsters_screen_test.dart`:

```dart
  for (final size in tabletWindowSizes) {
    testWidgets('lays out in a ${describeSize(size)} window', (tester) async {
      await _startGame(tester, size: size);
      expect(tester.takeException(), isNull);
      expect(find.byType(MonsterFigure), findsNWidgets(4));
    });
  }
```

`shapes_screen_test.dart`:

```dart
  for (final size in tabletWindowSizes) {
    testWidgets('lays out in a ${describeSize(size)} window', (tester) async {
      await _start(tester, size: size);
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('shapes_piece')), findsOneWidget);
    });
  }
```

`scene_screen_test.dart` (добавить импорт `screen_sizes.dart`):

```dart
  for (final size in tabletWindowSizes) {
    testWidgets('lays out in a ${describeSize(size)} window, with the picture whole and in the middle', (tester) async {
      useScreenSize(tester, size);
      await _openScene(tester, _seedCache, FakeAudioSink(), (root) => addTearDown(() => root.delete(recursive: true)));
      expect(tester.takeException(), isNull);

      // The AspectRatio inside SceneIllustration is the picture's own frame;
      // SceneIllustration itself fills whatever space it is given.
      final picture = tester.getRect(
        find.descendant(of: find.byType(SceneIllustration), matching: find.byType(AspectRatio)).first,
      );
      expect(picture.left, greaterThanOrEqualTo(0));
      expect(picture.right, lessThanOrEqualTo(size.width));
      expect(picture.center.dx, moreOrLessEquals(size.width / 2, epsilon: 1));
    });
  }
```

`SceneIllustration` в этом файле уже импортирован.

`scene_list_screen_test.dart`:

```dart
  for (final size in tabletWindowSizes) {
    testWidgets('lays out in a ${describeSize(size)} window', (tester) async {
      useScreenSize(tester, size);
      late Directory cacheRoot;

      await tester.runAsync(() async {
        cacheRoot = await Directory.systemTemp.createTemp('yandee_list_test_');
        await _seedScene(cacheRoot, 'farm', 'Ферма');
        final repository = ContentRepository(
          httpClient: MockClient((_) async => throw const SocketException('offline')),
          baseUrl: Uri.parse('https://example.invalid/v1/'),
          cacheRootProvider: () async => cacheRoot,
        );

        await tester.pumpWidget(MaterialApp(home: SceneListScreen(contentRepository: repository)));
        await _pumpAndSettleReal(tester);
      });
      addTearDown(() => cacheRoot.delete(recursive: true));

      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Ферма'), findsOneWidget);
    });
  }
```

`parents_screen_test.dart`:

```dart
  for (final size in tabletWindowSizes) {
    testWidgets('lays out in a ${describeSize(size)} window', (tester) async {
      useScreenSize(tester, size);
      await tester.pumpWidget(_Harness().build());
      expect(tester.takeException(), isNull);
      expect(find.text('Таймер игры'), findsOneWidget);
    });
  }
```

`about_screen_test.dart`:

```dart
  for (final size in tabletWindowSizes) {
    testWidgets('lays out in a ${describeSize(size)} window', (tester) async {
      useScreenSize(tester, size);
      await _pump(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('Yandee'), findsWidgets);
    });
  }
```

`guided_access_screen_test.dart`:

```dart
  for (final size in tabletWindowSizes) {
    testWidgets('lays out in a ${describeSize(size)} window', (tester) async {
      useScreenSize(tester, size);
      await tester.pumpWidget(const MaterialApp(home: GuidedAccessScreen()));
      expect(tester.takeException(), isNull);
    });
  }
```

`parental_gate_screen_test.dart`:

```dart
  for (final size in tabletWindowSizes) {
    testWidgets('lays out in a ${describeSize(size)} window, with every digit on screen', (tester) async {
      useScreenSize(tester, size);
      await _pumpHost(tester, seed: 5);
      expect(tester.takeException(), isNull);
      for (var digit = 0; digit < 10; digit++) {
        expect(find.byKey(ValueKey('parental_gate_digit_$digit')), findsOneWidget);
      }
    });
  }
```

`rest_screen_test.dart`:

```dart
  for (final size in tabletWindowSizes) {
    testWidgets('lays out in a ${describeSize(size)} window', (tester) async {
      useScreenSize(tester, size);
      await tester.pumpWidget(MaterialApp(home: RestScreen(playPhrase: () async {})));
      expect(tester.takeException(), isNull);
      expect(find.text('Пора отдохнуть!'), findsOneWidget);
    });
  }
```

- [ ] **Step 3: Run** `flutter test test/presentation/screens` и записать, какие из 27 новых тестов упали и с каким сообщением.

- [ ] **Step 4: Починить упавшие экраны**

Для каждого упавшего теста — по правилу из Global Constraints: содержимое вписывается в доступное место и стоит по центру, лишнее остаётся полями. Конкретно:

- переполнение по ширине или высоте в игре — игровое поле получает размер от `LayoutBuilder`/`constraints.biggest`, а не от ширины экрана; если поле рассчитано на вертикальный экран, оно вписывается в прямоугольник с пропорцией телефона (`Center` → `AspectRatio`) и не растягивается;
- переполнение в текстовом экране на низком альбомном окне — содержимое становится прокручиваемым (`SingleChildScrollView`) или сжимается (`FittedBox(fit: BoxFit.scaleDown)`, как клавиатура замка);
- числа размеров, заданные от ширины экрана (`MediaQuery…width * k`), считаются от короткой стороны доступного места.

После каждой правки — тесты этого файла целиком: прежние тесты на 390×844 должны проходить без изменений ожиданий.

- [ ] **Step 5: Run** `flutter analyze` и `flutter test` — без ошибок, все тесты проходят.

- [ ] **Step 6: Commit**

```bash
git add test/presentation/screens lib/presentation/screens
git commit -m "test(ipad): every screen lays out in iPad mini, iPad 13-inch and wide windows"
```

Если в Step 4 были правки экранов, в сообщении коммита вместо `test(ipad)` — `fix(ipad)` и одна строка о том, что именно не помещалось.

---

### Task 6: Прогон на симуляторах iPad

Тесты виджетов не видят того, как экран выглядит. Эта задача — глазами.

**Files:**
- Modify (только если найдено): экраны в `lib/presentation/`, `ios/Runner/Base.lproj/LaunchScreen.storyboard`

- [ ] **Step 1: Собрать и запустить на iPad 11″**

```bash
xcrun simctl boot "iPad Air 11-inch (M4)"
flutter build ios --simulator --debug
xcrun simctl install booted build/ios/iphonesimulator/Runner.app
xcrun simctl launch booted com.svezhka.kids.yandee
```

- [ ] **Step 2: Пройти все экраны и снять скриншоты**

Экраны: экран запуска, список сцен, сцена «Ферма» в режимах «Исследовать», «Найти», «Кто это?», «Фонарик», сцена «Лес» с картинкой «как в жизни», «Монстрики», «Фигурки», родительский замок, «Для родителей», «О приложении», подсказка про блокировку, экран «Пора отдохнуть!» (таймер на минимальное время).

Скриншоты — `xcrun simctl io booted screenshot <файл>.png` в папку scratchpad сессии, не в репозиторий.

- [ ] **Step 3: Сверить с критериями спеки (раздел 4)**

- нет переполнений и обрезанных элементов;
- поля по бокам сцены закрашены фоном экрана, а не чёрные;
- кнопки сцены (режимы, «как в жизни», назад) не меньше 44 pt и не теряются на большом экране;
- в «Монстриках» и «Фигурках» игровое поле стоит по центру, персонажи и поднос не растянуты;
- фонарик и касания попадают в предметы: нажать на три предмета в разных углах сцены и убедиться, что звучит название именно этого предмета;
- экран запуска: картинка по центру, без растяжения;
- перевёрнутый портрет: повернуть симулятор на 180° — игра переворачивается; на 90° — остаётся в портрете.

- [ ] **Step 4: Исправить найденное**

Каждая правка — отдельный цикл: тест виджета, который ловит проблему (если её можно выразить размером или положением), правка, `flutter test`. Если элемент управления на iPad выглядит мелким, он увеличивается через один общий коэффициент от короткой стороны экрана, а не отдельными числами на экран. Чисто визуальные правки (цвет полей, экран запуска) идут без теста, со скриншотом «до» и «после».

- [ ] **Step 5: Повторить Step 1–3 на iPad mini и iPad 13″**

```bash
xcrun simctl shutdown all
xcrun simctl boot "iPad mini (A17 Pro)"
```

и затем `"iPad Pro 13-inch (M5)"`. Достаточно списка сцен, одной сцены и обеих игр.

- [ ] **Step 6: Проверить, что iPhone не изменился**

Запустить на симуляторе iPhone, пройти список сцен, одну сцену, обе игры и меню для родителей. Сравнить со скриншотами в `docs/store/screenshots/`: вёрстка та же.

- [ ] **Step 7: Run** `flutter analyze` и `flutter test` — без ошибок, все тесты проходят.

- [ ] **Step 8: Commit** (если были правки)

```bash
git add lib ios/Runner/Base.lproj/LaunchScreen.storyboard test
git commit -m "fix(ipad): <что именно исправлено по прогону на симуляторах>"
```

---

## После плана

Вне этого плана, но нужно до отправки в App Store (см. спеку): скриншоты iPad 13″ (2064×2752), номер версии, текст «Что нового».
