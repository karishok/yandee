import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../audio/opposites_voice.dart';
import '../../audio/opposites_voice_player.dart';
import '../../domain/opposites/opposites.dart';
import '../../platform/usage_stats.dart';
import '../opposites/opposite_stages.dart';

const _paper = Color(0xFFFFF8F0);
const _buttonColor = Color(0xFFFFF0E1);
const _ink = Color(0xFF2B211A);
const _muted = Color(0xFFB9A592);
const _shadow = Color(0x24543410);

/// The stage colour of each pair, in turn.
const _stageColors = [
  Color(0xFFFFF0C2),
  Color(0xFFDCEFFB),
  Color(0xFFE6F4D8),
  Color(0xFFFBE1EA),
  Color(0xFFEDE3F7),
  Color(0xFFFFE6CD),
];

/// The "Противоположности" game: one thing at a time that the child
/// changes with their taps from one end of a pair to the other — a balloon
/// blown up until it is big, a train that grows long wagon by wagon, a cat
/// that wakes up — and the voice names each end as it is reached.
///
/// Nothing is asked of the child and nothing is wrong. The round arrow
/// brings the next pair; it pulses once both words have been heard.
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
  /// How long a pair waits untouched before the stage wiggles to invite a tap.
  static const hintDelay = Duration(seconds: 6);

  /// How long after a pair comes in the voice names its starting state.
  static const introDelay = Duration(milliseconds: 700);

  late final OppositesVoice _voice = widget.voiceFactory?.call() ?? OppositesVoicePlayer();
  late final OppositesGame _game = widget.gameFactory?.call() ?? OppositesGame();
  late final StageHooks _hooks = StageHooks(voice: _voice, onWord: _onWord);

  /// The words of this pair heard so far, and the last one.
  final Set<String> _heard = {};
  String? _lastWord;
  int _hints = 0;
  Timer? _hint;
  Timer? _intro;

  @override
  void initState() {
    super.initState();
    UsageStats.instance.count('opposites.open');
    _armHint();
    _introduce();
  }

  @override
  void dispose() {
    _hint?.cancel();
    _intro?.cancel();
    _voice.dispose();
    super.dispose();
  }

  void _armHint() {
    _hint?.cancel();
    _hint = Timer(hintDelay, () {
      if (!mounted) return;
      setState(() => _hints++);
      _armHint();
    });
  }

  /// Names where the thing starts, once the pair is on the screen.
  void _introduce() {
    _intro?.cancel();
    final pair = _game.pair;
    if (!pair.startsAtFirst) return;
    _intro = Timer(introDelay, () {
      if (mounted && _heard.isEmpty) _hooks.say(pair.first.id);
    });
  }

  void _onWord(String sideId) {
    if (!mounted) return;
    setState(() {
      _heard.add(sideId);
      _lastWord = sideId;
    });
  }

  void _next() => _go(_game.next);

  /// Moves to another pair, with [move] choosing which.
  void _go(VoidCallback move) {
    _voice.stop();
    _voice.play(OppositeSound.pop);
    setState(() {
      move();
      _heard.clear();
      _lastWord = null;
    });
    _armHint();
    _introduce();
  }

  bool get _pairHeard => _game.pair.sides.every((side) => _heard.contains(side.id));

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
                  child: Listener(
                    // Any touch on the stage puts off the hint.
                    onPointerDown: (_) => _armHint(),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 350),
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: ScaleTransition(scale: Tween(begin: .92, end: 1.0).animate(animation), child: child),
                      ),
                      child: _buildStage(),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _RoundButton(
                      key: const ValueKey('opposites_previous_button'),
                      icon: Icons.arrow_back_ios_new_rounded,
                      tooltip: 'Назад',
                      size: 72,
                      onPressed: () => _go(_game.previous),
                    ),
                    _NextButton(ready: _pairHeard, onPressed: _next),
                  ],
                ),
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

  Widget _buildStage() {
    final pair = _game.pair;
    return Container(
      key: ValueKey('opposites_pair_${pair.id}'),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: _stageColors[_game.index % _stageColors.length],
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [BoxShadow(color: _shadow, blurRadius: 16, offset: Offset(0, 8))],
      ),
      child: Column(
        children: [
          Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 0), child: _buildWords(pair)),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: TweenAnimationBuilder<double>(
                key: ValueKey('hint_$_hints'),
                tween: Tween(begin: _hints == 0 ? 1 : 0, end: 1),
                duration: const Duration(milliseconds: 700),
                builder: (context, t, child) => Transform.rotate(
                  angle: .03 * math.sin(4 * math.pi * t) * (1 - t),
                  child: child,
                ),
                child: oppositeStage(pair.id, _hooks),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Both words of the pair, for the parent; the one just said stands out.
  Widget _buildWords(OppositePair pair) {
    Widget word(OppositeSide side) {
      final lit = side.id == _lastWord;
      return AnimatedDefaultTextStyle(
        duration: const Duration(milliseconds: 250),
        style: TextStyle(
          fontSize: lit ? 30 : 22,
          fontWeight: FontWeight.w700,
          color: lit ? _ink : _muted,
        ),
        child: Text(side.word, key: ValueKey('opposites_word_${side.id}')),
      );
    }

    return SizedBox(
      height: 44,
      child: FittedBox(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            word(pair.first),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Text('—', style: TextStyle(fontSize: 22, color: _muted)),
            ),
            word(pair.second),
          ],
        ),
      ),
    );
  }
}

/// The way to the next pair. It always works; once both words have been
/// heard it turns yellow and pulses, to say "now this".
class _NextButton extends StatelessWidget {
  const _NextButton({required this.ready, required this.onPressed});

  final bool ready;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final button = _RoundButton(
      key: const ValueKey('opposites_next_button'),
      icon: Icons.arrow_forward_ios_rounded,
      tooltip: 'Дальше',
      size: 72,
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
