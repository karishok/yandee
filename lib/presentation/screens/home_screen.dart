import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/content_repository.dart';
import '../../domain/shapes/shape_picture.dart';
import '../../platform/review_prompt.dart';
import '../monsters/monster_art.dart';
import '../monsters/monsters_thumbnail.dart';
import '../opposites/opposite_art.dart';
import '../shapes/shape_picture_view.dart';
import 'counting_screen.dart';
import 'letters_screen.dart';
import 'monsters_screen.dart';
import 'opposites_screen.dart';
import 'parental_gate_screen.dart';
import 'parents_screen.dart';
import 'scene_list_screen.dart';
import 'shapes_screen.dart';

/// The first screen: big cards, one per game. The ten picture scenes
/// are one of them, behind the «Слова» card.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.contentRepository,
    this.scenesScreenBuilder,
    this.monstersScreenBuilder,
    this.shapesScreenBuilder,
    this.oppositesScreenBuilder,
    this.countingScreenBuilder,
    this.lettersScreenBuilder,
    this.reviewPrompter,
  });

  final ContentRepository contentRepository;

  /// Builds the screen each card opens. Each defaults to the real one;
  /// tests pass screens that need no audio plugin.
  final WidgetBuilder? scenesScreenBuilder;
  final WidgetBuilder? monstersScreenBuilder;
  final WidgetBuilder? shapesScreenBuilder;
  final WidgetBuilder? oppositesScreenBuilder;
  final WidgetBuilder? countingScreenBuilder;
  final WidgetBuilder? lettersScreenBuilder;

  /// Asks the store for its rating sheet when a parent leaves the parents
  /// menu — the one moment the phone is surely in an adult's hands.
  /// Defaults to [ReviewPrompter.instance].
  final ReviewPrompter? reviewPrompter;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

/// The scenes on the «Слова» card, two by two.
const _sceneThumbs = ['farm', 'zoo', 'sea', 'toys'];

class _HomeScreenState extends State<HomeScreen> {
  /// True while the gate (or the parents menu behind it) is open, so a second
  /// tap on the gear can't stack a second gate.
  bool _gateOpen = false;

  void _open(WidgetBuilder builder) => Navigator.of(context).push(MaterialPageRoute(builder: builder));

  @override
  Widget build(BuildContext context) {
    final cards = [
      _GameCard(
        key: const ValueKey('scenes_card'),
        title: 'Слова',
        onTap: () => _open(
            widget.scenesScreenBuilder ?? (_) => SceneListScreen(contentRepository: widget.contentRepository)),
        picture: const _ScenesCollage(),
      ),
      _GameCard(
        key: const ValueKey('monsters_card'),
        title: 'Цвета',
        onTap: () => _open(widget.monstersScreenBuilder ?? (_) => const MonstersScreen()),
        picture: const MonstersThumbnail(),
      ),
      _GameCard(
        key: const ValueKey('shapes_game_card'),
        title: 'Фигуры',
        onTap: () => _open(widget.shapesScreenBuilder ?? (_) => const ShapesScreen()),
        picture: ColoredBox(
          color: const Color(0xFFFFF0E1),
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Center(child: ShapePictureView(picture: shapePictures[1], filled: const {0, 1, 2})),
          ),
        ),
      ),
      _GameCard(
        key: const ValueKey('opposites_card'),
        title: 'Противоположности',
        onTap: () => _open(widget.oppositesScreenBuilder ?? (_) => const OppositesScreen()),
        picture: ColoredBox(
          color: const Color(0xFFDCEFFB),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(children: [
              Expanded(child: OppositeArt.image('car', alignment: Alignment.center)),
              const SizedBox(height: 8),
              Expanded(child: OppositeArt.image('snail', alignment: Alignment.center)),
            ]),
          ),
        ),
      ),
      _GameCard(
        key: const ValueKey('counting_card'),
        title: 'Цифры',
        onTap: () => _open(widget.countingScreenBuilder ?? (_) => const CountingScreen()),
        picture: const _CountingThumbnail(),
      ),
      _GameCard(
        key: const ValueKey('letters_card'),
        title: 'Буквы',
        onTap: () => _open(widget.lettersScreenBuilder ?? (_) => const LettersScreen()),
        picture: const _LettersThumbnail(),
      ),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Yandee'), actions: [_settingsButton(context)]),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: LayoutBuilder(builder: (context, constraints) {
              // Two in a row on a tall screen, three on a wide one; the cards
              // share out the whole screen.
              const pad = 16.0, gap = 16.0;
              final wide = constraints.maxWidth > constraints.maxHeight * .75;
              final columns = wide ? 3 : 2;
              final rows = (cards.length / columns).ceil();
              final width = (constraints.maxWidth - 2 * pad - (columns - 1) * gap) / columns;
              final height = (constraints.maxHeight - 2 * pad - (rows - 1) * gap) / rows;
              return GridView.count(
                padding: const EdgeInsets.all(pad),
                crossAxisCount: columns,
                crossAxisSpacing: gap,
                mainAxisSpacing: gap,
                // Never squatter than square-ish, never taller than 1:2 —
                // unless that would push the last row off the screen.
                childAspectRatio: math.max((width / height).clamp(.5, 1.1), width / height),
                children: cards,
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _settingsButton(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: IconButton(
        key: const ValueKey('settings_button'),
        icon: const Icon(Icons.settings),
        tooltip: 'Для родителей',
        onPressed: () async {
          if (_gateOpen) return;
          _gateOpen = true;
          final navigator = Navigator.of(context);
          try {
            if (!await passParentalGate(navigator)) return;
            final prompter = widget.reviewPrompter ?? ReviewPrompter.instance;
            await navigator.push(MaterialPageRoute(builder: (_) => ParentsScreen(reviewPrompter: prompter)));
            await prompter.maybeAsk();
          } finally {
            _gateOpen = false;
          }
        },
      ),
    );
  }
}

class _GameCard extends StatelessWidget {
  const _GameCard({super.key, required this.title, required this.picture, required this.onTap});

  final String title;
  final Widget picture;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: title,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: picture),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Four scene pictures, two by two: "there are many in here".
class _ScenesCollage extends StatelessWidget {
  const _ScenesCollage();

  @override
  Widget build(BuildContext context) {
    Widget thumb(String id) => Expanded(
          child: Image.asset(
            'assets/demo_content/$id/thumb.png',
            fit: BoxFit.cover,
            excludeFromSemantics: true,
            errorBuilder: (context, error, stackTrace) => const ColoredBox(color: Color(0xFFE0E0E0)),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
            child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [thumb(_sceneThumbs[0]), thumb(_sceneThumbs[1])])),
        Expanded(
            child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [thumb(_sceneThumbs[2]), thumb(_sceneThumbs[3])])),
      ],
    );
  }
}

/// A monster with three carrots: "count the treats".
class _CountingThumbnail extends StatelessWidget {
  const _CountingThumbnail();

  @override
  Widget build(BuildContext context) {
    Widget carrot() => Expanded(
          child: Image.asset('${monstersArtFolder}orange_carrot.webp', excludeFromSemantics: true),
        );
    return ColoredBox(
      color: const Color(0xFFFFF0E1),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
        child: Column(
          children: [
            Expanded(flex: 2, child: Row(children: [carrot(), carrot(), carrot()])),
            Expanded(
              flex: 3,
              child: Image.asset('${monstersArtFolder}orange_idle.webp', excludeFromSemantics: true),
            ),
          ],
        ),
      ),
    );
  }
}

/// A big «М» and the bear it brings out: "tap the letter".
class _LettersThumbnail extends StatelessWidget {
  const _LettersThumbnail();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFFFBEBDB),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Row(
          children: [
            const Expanded(
              child: FittedBox(
                child: Text(
                  'М',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFB0662E),
                    height: 1,
                    shadows: [Shadow(color: Color(0xFF73401A), offset: Offset(0, 3))],
                  ),
                ),
              ),
            ),
            Expanded(child: Image.asset('assets/letters/teddy_bear.webp', excludeFromSemantics: true)),
          ],
        ),
      ),
    );
  }
}
