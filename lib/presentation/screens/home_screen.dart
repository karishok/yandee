import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/content_repository.dart';
import '../../platform/review_prompt.dart';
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
        picture: const _Cover('home_words', Color(0xFFA0D9FB)),
      ),
      _GameCard(
        key: const ValueKey('monsters_card'),
        title: 'Цвета',
        onTap: () => _open(widget.monstersScreenBuilder ?? (_) => const MonstersScreen()),
        picture: const _Cover('home_colors', Color(0xFFDAAAE5)),
      ),
      _GameCard(
        key: const ValueKey('shapes_game_card'),
        title: 'Фигуры',
        onTap: () => _open(widget.shapesScreenBuilder ?? (_) => const ShapesScreen()),
        picture: const _Cover('home_shapes', Color(0xFFFCE168)),
      ),
      _GameCard(
        key: const ValueKey('opposites_card'),
        title: 'Противоположности',
        onTap: () => _open(widget.oppositesScreenBuilder ?? (_) => const OppositesScreen()),
        picture: const _Cover('home_opposites', Color(0xFFC0E678)),
      ),
      _GameCard(
        key: const ValueKey('counting_card'),
        title: 'Цифры',
        onTap: () => _open(widget.countingScreenBuilder ?? (_) => const CountingScreen()),
        picture: const _Cover('home_numbers', Color(0xFFFCBB78)),
      ),
      _GameCard(
        key: const ValueKey('letters_card'),
        title: 'Буквы',
        onTap: () => _open(widget.lettersScreenBuilder ?? (_) => const LettersScreen()),
        picture: const _Cover('home_letters', Color(0xFFFCAFBC)),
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

/// A game's painted cover, from assets/home/: a square picture on its own
/// pastel ground, which [background] carries on past the square when the
/// card is taller or wider.
class _Cover extends StatelessWidget {
  const _Cover(this.name, this.background);

  final String name;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: background,
      child: Image.asset('assets/home/$name.webp', fit: BoxFit.contain, excludeFromSemantics: true),
    );
  }
}
