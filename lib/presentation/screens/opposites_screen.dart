import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../audio/opposites_voice.dart';
import '../../audio/opposites_voice_player.dart';
import '../../domain/opposites/opposites.dart';
import '../opposites/opposite_art.dart';

const _paper = Color(0xFFFFF8F0);
const _buttonColor = Color(0xFFFFF0E1);
const _ink = Color(0xFF2B211A);
const _shadow = Color(0x24543410);

/// The two card colours of each pair, in turn.
const _cardColors = [
  (Color(0xFFFFF0C2), Color(0xFFDCEFFB)),
  (Color(0xFFE6F4D8), Color(0xFFFBE1EA)),
  (Color(0xFFEDE3F7), Color(0xFFFFE6CD)),
];

/// The "Противоположности" game: two pictures that differ in one quality —
/// a big ball and a small one. A tap on a picture says its word and makes
/// it move the way the word means; the round arrow brings the next pair.
///
/// Nothing is asked of the child and nothing is wrong: like a board book,
/// it is there to be tapped, and the words come with the taps.
class OppositesScreen extends StatefulWidget {
  const OppositesScreen({super.key, this.voiceFactory, this.gameFactory});

  /// Makes the sound output; tests pass a fake.
  final OppositesVoice Function()? voiceFactory;

  /// Makes the game; tests pass their own.
  final OppositesGame Function()? gameFactory;

  @override
  State<OppositesScreen> createState() => _OppositesScreenState();
}

class _OppositesScreenState extends State<OppositesScreen> {
  /// How long a pair waits untouched before a picture hops to invite a tap.
  static const hintDelay = Duration(seconds: 6);

  late final OppositesVoice _voice = widget.voiceFactory?.call() ?? OppositesVoicePlayer();
  late final OppositesGame _game = widget.gameFactory?.call() ?? OppositesGame();

  /// Bumped on each tap of a side, to start its movement again.
  final List<int> _runs = [0, 0];

  /// Bumped when the elephant stomps: the whole pair shakes.
  int _stomps = 0;
  Timer? _hint;

  @override
  void initState() {
    super.initState();
    _armHint();
  }

  @override
  void dispose() {
    _hint?.cancel();
    _voice.dispose();
    super.dispose();
  }

  void _armHint() {
    _hint?.cancel();
    _hint = Timer(hintDelay, () {
      if (!mounted || _game.heard.isNotEmpty) return;
      setState(() => _runs[0]++);
    });
  }

  void _tap(int side) {
    _hint?.cancel();
    final line = _game.tap(side);
    setState(() {
      _runs[side]++;
      if (_game.pair.sides[side].id == 'big') _stomps++;
    });
    unawaited(_voice.say(line));
  }

  void _next() {
    _voice.stop();
    _voice.playPop();
    setState(() {
      _game.next();
      _runs
        ..[0] = 0
        ..[1] = 0;
    });
    _armHint();
  }

  @override
  Widget build(BuildContext context) {
    // A swipe from the screen edge must not throw a toddler back to the
    // menu; the round back button still works.
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: _paper,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              children: [
                _buildBar(),
                const SizedBox(height: 12),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 350),
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: ScaleTransition(scale: Tween(begin: .92, end: 1.0).animate(animation), child: child),
                    ),
                    child: _Shake(key: ValueKey('pair_${_game.pair.id}'), run: _stomps, child: _buildPair()),
                  ),
                ),
                const SizedBox(height: 12),
                _NextButton(ready: _game.pairHeard, onPressed: _next),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBar() {
    return SizedBox(
      height: 60,
      child: Row(
        children: [
          _RoundButton(
            key: const ValueKey('opposites_back_button'),
            icon: Icons.arrow_back_ios_new_rounded,
            tooltip: 'Назад',
            size: 56,
            onPressed: () => Navigator.of(context).pop(),
          ),
          Expanded(
            child: Semantics(
              label: 'Пара ${_game.index + 1} из ${_game.pairCount}',
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (var i = 0; i < _game.pairCount; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      width: i == _game.index ? 14 : 10,
                      height: i == _game.index ? 14 : 10,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i == _game.index ? const Color(0xFFF08A3A) : const Color(0xFFE8D6C2),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 56),
        ],
      ),
    );
  }

  Widget _buildPair() {
    final pair = _game.pair;
    final colors = _cardColors[_game.index % _cardColors.length];
    return LayoutBuilder(
      key: ValueKey('opposites_pair_${pair.id}'),
      builder: (context, constraints) {
        // Stacked on a tall screen, side by side on a wide one.
        final wide = constraints.maxWidth > constraints.maxHeight;
        final cards = [
          for (final (i, side) in pair.sides.indexed)
            Expanded(
              child: _SideCard(
                key: ValueKey('opposites_side_${side.id}'),
                side: side,
                color: i == 0 ? colors.$1 : colors.$2,
                run: _runs[i],
                onTap: () => _tap(i),
              ),
            ),
        ];
        const gap = SizedBox(width: 14, height: 14);
        return wide
            ? Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [cards[0], gap, cards[1]])
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [cards[0], gap, cards[1]]);
      },
    );
  }
}

/// One picture on its card, with its word written above it for the parent.
class _SideCard extends StatelessWidget {
  const _SideCard({super.key, required this.side, required this.color, required this.run, required this.onTap});

  final OppositeSide side;
  final Color color;
  final int run;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: side.word,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(28),
            boxShadow: const [BoxShadow(color: _shadow, blurRadius: 16, offset: Offset(0, 8))],
          ),
          child: LayoutBuilder(builder: (context, constraints) {
            final fontSize = (constraints.maxHeight * .085).clamp(18.0, 34.0);
            return Stack(
              children: [
                Positioned(
                  left: 20,
                  top: 14,
                  child: Text(
                    side.word,
                    style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w700, color: _ink),
                  ),
                ),
                Positioned.fill(
                  top: fontSize * 1.6 + 14,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    child: Center(
                      child: _Moving(side: side, run: run),
                    ),
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

/// Plays the side's movement, and its picture's own little show, once
/// each time [run] changes.
class _Moving extends StatelessWidget {
  const _Moving({required this.side, required this.run});

  final OppositeSide side;
  final int run;

  OppositeMotion get motion => side.motion;

  Duration get _duration => Duration(
          milliseconds: switch (side.id) {
        'small' => 1800,
        'long' => 1800,
        'day' || 'night' => 1600,
        'asleep' => 2200,
        'many' || 'full' => 1100,
        _ => switch (motion) {
            OppositeMotion.hop => 600,
            OppositeMotion.heavyHop => 900,
            OppositeMotion.float => 2200,
            OppositeMotion.shudder => 650,
            OppositeMotion.dash => 1300,
            OppositeMotion.creep => 2600,
            OppositeMotion.sway => 1000,
            OppositeMotion.grow => 1100,
            OppositeMotion.squash => 800,
            OppositeMotion.still => 1000,
          },
      });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: ValueKey(run),
      tween: Tween(begin: run == 0 ? 1 : 0, end: 1),
      duration: _duration,
      builder: (context, t, _) => _transform(t, OppositeArt(side.id, t: t >= 1 ? 0 : t)),
    );
  }

  Widget _transform(double t, Widget child) {
    final arc = math.sin(math.pi * t);
    switch (motion) {
      case OppositeMotion.still:
        return child;
      case OppositeMotion.grow:
        return Transform.scale(scaleY: 1 + .14 * arc, scaleX: 1 - .03 * arc, alignment: Alignment.bottomCenter, child: child);
      case OppositeMotion.squash:
        return Transform.scale(scaleY: 1 - .3 * arc, scaleX: 1 + .1 * arc, alignment: Alignment.bottomCenter, child: child);
      case OppositeMotion.hop:
        final land = t > .8 ? math.sin(math.pi * (t - .8) / .2) : 0.0;
        return FractionalTranslation(
          translation: Offset(0, -.22 * (t < .8 ? math.sin(math.pi * t / .8) : 0)),
          child: Transform.scale(scaleY: 1 - .08 * land, scaleX: 1 + .05 * land, alignment: Alignment.bottomCenter, child: child),
        );
      case OppositeMotion.heavyHop:
        final up = t < .7 ? math.sin(math.pi * t / .7) : 0.0;
        final land = t > .7 ? math.sin(math.pi * (t - .7) / .3) : 0.0;
        return FractionalTranslation(
          translation: Offset(0, -.08 * up),
          child: Transform.scale(scaleY: 1 - .1 * land, scaleX: 1 + .07 * land, alignment: Alignment.bottomCenter, child: child),
        );
      case OppositeMotion.float:
        return FractionalTranslation(translation: Offset(.05 * math.sin(4 * math.pi * t) * arc, -.4 * arc), child: child);
      case OppositeMotion.shudder:
        return FractionalTranslation(translation: Offset(.025 * math.sin(12 * math.pi * t) * (1 - t), 0), child: child);
      case OppositeMotion.dash:
        // Off to the right, then back in from the left.
        final double x;
        if (t < .45) {
          x = 1.4 * math.pow(t / .45, 2);
        } else {
          x = -1.4 * math.pow(1 - (t - .45) / .55, 2);
        }
        return FractionalTranslation(translation: Offset(t >= 1 ? 0 : x, 0), child: child);
      case OppositeMotion.creep:
        return FractionalTranslation(translation: Offset(.1 * arc, 0), child: child);
      case OppositeMotion.sway:
        return Transform.rotate(angle: .12 * math.sin(2 * math.pi * t) * (1 - t), alignment: Alignment.bottomCenter, child: child);
    }
  }
}

/// Shakes [child] as the elephant lands, each time [run] changes.
class _Shake extends StatelessWidget {
  const _Shake({super.key, required this.run, required this.child});

  final int run;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        key: ValueKey('shake_$run'),
        tween: Tween(begin: run == 0 ? 1 : 0, end: 1),
        // Matches the elephant's heavy hop: the shake starts as it lands.
        duration: const Duration(milliseconds: 1300),
        builder: (context, t, child) {
          final k = ((t - .45) / .55).clamp(0.0, 1.0);
          final dx = k == 0 || k == 1 ? 0.0 : 7 * math.sin(10 * math.pi * k) * (1 - k);
          return Transform.translate(offset: Offset(dx, dx.abs() * .4), child: child);
        },
        child: child,
      );
}

/// The way to the next pair. It always works; once both pictures have
/// been heard it grows and pulses, to say "now this".
class _NextButton extends StatelessWidget {
  const _NextButton({required this.ready, required this.onPressed});

  final bool ready;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final button = _RoundButton(
      key: const ValueKey('opposites_next_button'),
      icon: Icons.arrow_forward_rounded,
      tooltip: 'Дальше',
      size: 76,
      color: ready ? const Color(0xFFF6C447) : _buttonColor,
      onPressed: onPressed,
    );
    if (!ready) return button;
    return _Pulse(child: button);
  }
}

class _Pulse extends StatefulWidget {
  const _Pulse({required this.child});

  final Widget child;

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _beat =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);

  @override
  void dispose() {
    _beat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(
        scale: Tween(begin: 1.0, end: 1.12).animate(CurvedAnimation(parent: _beat, curve: Curves.easeInOut)),
        child: widget.child,
      );
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.size,
    required this.onPressed,
    this.color = _buttonColor,
  });

  final IconData icon;
  final String tooltip;
  final double size;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: const [BoxShadow(color: _shadow, blurRadius: 16, offset: Offset(0, 6))],
        ),
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(onTap: onPressed, child: Icon(icon, color: _ink, size: size * .5)),
        ),
      ),
    );
  }
}
