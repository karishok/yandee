import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../audio/letters_voice.dart';
import '../../audio/letters_voice_player.dart';
import '../../domain/letters/letters.dart';
import '../../platform/usage_stats.dart';

const _paper = Color(0xFFFFF8F0);
const _buttonColor = Color(0xFFFFF0E1);
const _ink = Color(0xFF2B211A);
const _accent = Color(0xFFE8573C);
const _shadow = Color(0x24543410);

/// The two ways to play, as in the picture scenes.
enum LettersMode { explore, find }

/// Where the pictures a letter brings out settle, as shares of the play
/// area: the four corners around the letter.
const _slots = [Offset(.22, .2), Offset(.78, .2), Offset(.22, .78), Offset(.78, .78)];

/// The "Буквы" game.
///
/// Explore: a big letter in the middle works like a toy box. Each tap and
/// it sings its sound («м-м-м»), and one more thing on that sound comes out
/// from behind it and sits in a corner, named. When all are out, a tap
/// makes them all hop. A strip at the bottom picks any letter; after a
/// while with all pictures out the next letter comes by itself.
///
/// Find: three letters, and the voice asks «Где м-м-м?». A wrong letter
/// gives a little shake and «Попробуй ещё раз», then the question again; it
/// doesn't say its own sound, which would only muddle the asked one. The
/// right one brings out a picture, and the next question comes by itself.
class LettersScreen extends StatefulWidget {
  const LettersScreen({super.key, this.voiceFactory, this.random});

  /// Makes the sound output; tests pass a fake.
  final LettersVoice Function()? voiceFactory;

  /// Tests pass a seeded one.
  final math.Random? random;

  @override
  State<LettersScreen> createState() => _LettersScreenState();
}

class _LettersScreenState extends State<LettersScreen> {
  static const singTime = Duration(milliseconds: 1100);
  static const flyTime = Duration(milliseconds: 900);
  static const autoNext = Duration(seconds: 7);
  static const askAgain = Duration(seconds: 8);

  late final LettersVoice _voice = widget.voiceFactory?.call() ?? LettersVoicePlayer();
  late final math.Random _random = widget.random ?? math.Random();
  final ScrollController _strip = ScrollController();

  LettersMode _mode = LettersMode.explore;

  // Explore.
  int _index = 0;
  int _visit = 0;
  List<LetterWord> _queue = [];
  final List<LetterWord> _out = [];
  List<int> _slotOrder = [0, 1, 2, 3];
  int _singRun = 0;
  int _hopRun = 0;
  int _tapRun = 0;
  int _tapped = -1;
  bool _busy = false;

  // Find.
  int _round = 0;
  List<int> _choices = [];
  int _target = 0;
  int _lastTarget = -1;
  int? _won;
  LetterWord? _prize;
  final Map<int, int> _wiggle = {};
  bool _askedWhere = false;
  int _asks = 0;

  /// Pending steps; all cancelled when the letter, round or mode changes.
  final List<Timer> _timers = [];
  Timer? _idle;

  /// Bumped on every change of letter, round or mode, so an `await` that
  /// comes back to a different game drops what it was about to do.
  int _gen = 0;

  @override
  void initState() {
    super.initState();
    UsageStats.instance.count('letters.open');
    _showLetter(0);
  }

  @override
  void dispose() {
    _cancel();
    _voice.dispose();
    _strip.dispose();
    super.dispose();
  }

  void _later(Duration delay, VoidCallback step) {
    final gen = _gen;
    _timers.add(Timer(delay, () {
      if (mounted && gen == _gen) step();
    }));
  }

  void _cancel() {
    for (final timer in _timers) {
      timer.cancel();
    }
    _timers.clear();
    _idle?.cancel();
  }

  Letter get _letter => letters[_index];

  Color get _color => Color(_letter.color);

  // ── Explore ──

  void _showLetter(int index) {
    _cancel();
    _gen++;
    _voice.stop();
    setState(() {
      _index = index;
      _visit++;
      _queue = List.of(letters[index].words)..shuffle(_random);
      _out.clear();
      _slotOrder = [0, 1, 2, 3]..shuffle(_random);
      _busy = false;
      _tapped = -1;
    });
    _precache(letters[index]);
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollStripTo(index));
  }

  void _precache(Letter letter) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      for (final word in letter.words) {
        unawaited(precacheImage(AssetImage(word.picture), context, onError: (_, __) {}));
      }
    });
  }

  void _scrollStripTo(int index) {
    if (!_strip.hasClients) return;
    final position = _strip.position;
    final target = (index * _chipExtent - (position.viewportDimension - _chipExtent) / 2)
        .clamp(position.minScrollExtent, position.maxScrollExtent);
    unawaited(_strip.animateTo(target, duration: const Duration(milliseconds: 400), curve: Curves.easeOut));
  }

  Future<void> _tapLetter() async {
    if (_busy) return;
    _busy = true;
    _idle?.cancel();
    final gen = _gen;
    setState(() => _singRun++);
    if (_queue.isEmpty) {
      setState(() => _hopRun++);
      await Future.any([_voice.sayLetter(_letter), Future<void>.delayed(singTime)]);
      if (!mounted || gen != _gen) return;
      _busy = false;
      _armAutoNext();
      return;
    }
    // The picture starts coming out as the sound fades.
    await Future.any([_voice.sayLetter(_letter), Future<void>.delayed(singTime)]);
    if (!mounted || gen != _gen) return;
    final word = _queue.removeAt(0);
    setState(() => _out.add(word));
    _later(flyTime * .55, () => unawaited(_voice.sayWord(word)));
    _later(flyTime, () {
      _busy = false;
      _armAutoNext();
    });
  }

  void _tapPicture(int i) {
    _idle?.cancel();
    setState(() {
      _tapped = i;
      _tapRun++;
    });
    unawaited(_voice.sayPicture(_out[i]));
    _armAutoNext();
  }

  /// With every picture out and nothing touched for a while, the next
  /// letter comes by itself.
  void _armAutoNext() {
    _idle?.cancel();
    if (_queue.isNotEmpty || _mode != LettersMode.explore) return;
    _idle = Timer(autoNext, () {
      if (mounted) _showLetter((_index + 1) % letters.length);
    });
  }

  // ── Find ──

  void _setMode(LettersMode mode) {
    if (mode == _mode) return;
    _cancel();
    _gen++;
    _voice.stop();
    setState(() => _mode = mode);
    if (mode == LettersMode.explore) {
      _showLetter(_index);
    } else {
      _askedWhere = false;
      _newRound();
    }
  }

  void _newRound() {
    _cancel();
    _gen++;
    int target;
    do {
      target = _random.nextInt(letters.length);
    } while (target == _lastTarget);
    _lastTarget = target;
    final others = [for (var i = 0; i < letters.length; i++) if (i != target) i]..shuffle(_random);
    setState(() {
      _round++;
      _target = target;
      _choices = [target, others[0], others[1]]..shuffle(_random);
      _won = null;
      _prize = null;
      _wiggle.clear();
      _busy = true;
      _asks = 0;
    });
    _precache(letters[target]);
    _later(const Duration(milliseconds: 900), () {
      _busy = false;
      unawaited(_ask());
    });
  }

  Future<void> _ask() async {
    final gen = _gen;
    _idle?.cancel();
    if (!_askedWhere) {
      _askedWhere = true;
      await _voice.sayWhere();
      if (!mounted || gen != _gen) return;
    }
    unawaited(_voice.sayLetter(letters[_target]));
    _idle = Timer(askAgain, () {
      if (!mounted || gen != _gen || _won != null || _asks >= 2) return;
      _asks++;
      unawaited(_ask());
    });
  }

  Future<void> _tapChoice(int letterIndex) async {
    if (_busy || _won != null) return;
    final gen = _gen;
    _idle?.cancel();
    if (letterIndex != _target) {
      // Not that one: «Попробуй ещё раз» (Karina: saying the wrong letter only
      // muddles the asked one), then the question again.
      _busy = true;
      setState(() => _wiggle[letterIndex] = (_wiggle[letterIndex] ?? 0) + 1);
      await _voice.sayTryAgain();
      if (!mounted || gen != _gen) return;
      _later(const Duration(milliseconds: 250), () {
        _busy = false;
        _asks = 0;
        unawaited(_ask());
      });
      return;
    }
    final letter = letters[letterIndex];
    final word = letter.words[_random.nextInt(letter.words.length)];
    setState(() {
      _won = letterIndex;
      _singRun++;
    });
    await Future.any([_voice.sayLetter(letter), Future<void>.delayed(singTime)]);
    if (!mounted || gen != _gen) return;
    setState(() => _prize = word);
    _later(const Duration(milliseconds: 450), () => unawaited(_voice.sayWord(word)));
    _later(const Duration(milliseconds: 3200), _newRound);
  }

  // ── Layout ──

  static const _chipExtent = 60.0;

  @override
  Widget build(BuildContext context) {
    final explore = _mode == LettersMode.explore;
    final tint = explore ? Color.lerp(_paper, _color, .12)! : _paper;
    // A swipe from the screen edge must not throw a toddler back to the
    // menu; the round back button still works.
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: _paper,
        body: AnimatedContainer(
          duration: const Duration(milliseconds: 600),
          decoration: BoxDecoration(
            gradient: RadialGradient(center: const Alignment(0, -.2), radius: 1.1, colors: [Colors.white, tint]),
          ),
          child: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Row(
                    children: [
                      _RoundButton(
                        key: const ValueKey('letters_back_button'),
                        icon: Icons.arrow_back_ios_new_rounded,
                        tooltip: 'Назад',
                        size: 56,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: _ModeSwitch(
                                mode: _mode, color: explore ? _color : _accent, onChanged: _setMode),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, c) => explore ? _buildExplore(c.biggest) : _buildFind(c.biggest),
                  ),
                ),
                if (explore) _buildStrip(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildExplore(Size size) {
    final letter = _letter;
    final letterSide = math.min(math.min(size.width * .46, size.height * .42), 300.0);
    final center = Offset(size.width / 2, size.height * .48);
    final letterRect = Rect.fromCenter(center: center, width: letterSide, height: letterSide);
    final pic = math.min(math.min(size.width * .3, size.height * .25), 220.0);
    final children = <Widget>[];

    for (final (i, word) in _out.indexed) {
      final s = _slots[_slotOrder[i]];
      final wide = size.width > size.height;
      final x = wide ? (s.dx < .5 ? .2 : .8) : s.dx;
      final slotCenter = Offset(size.width * x, size.height * s.dy);
      children.add(_Flight(
        key: ValueKey('letters_word_${_visit}_$i'),
        from: letterRect,
        to: Rect.fromCenter(center: slotCenter, width: pic, height: pic * 1.15),
        duration: flyTime,
        child: _Hop(
          run: _hopRun,
          delay: Duration(milliseconds: 150 + 120 * i),
          child: _Wiggle(
            run: _tapped == i ? _tapRun : 0,
            child: Semantics(
              button: true,
              label: word.word,
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (_) => _tapPicture(i),
                child: _Picture(word: word, color: Color(letter.color), side: pic),
              ),
            ),
          ),
        ),
      ));
    }

    children.add(Positioned.fromRect(
      rect: letterRect,
      child: Semantics(
        button: true,
        label: 'Буква ${letter.char}',
        excludeSemantics: true,
        child: GestureDetector(
          key: const ValueKey('letters_letter'),
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => unawaited(_tapLetter()),
          child: _Drop(
            key: ValueKey('letters_drop_$_visit'),
            child: _Sing(run: _singRun, child: _BigLetter(letter: letter, side: letterSide)),
          ),
        ),
      ),
    ));
    return Stack(clipBehavior: Clip.none, children: children);
  }

  Widget _buildFind(Size size) {
    final wide = size.width > size.height;
    final side = math.min(math.min(size.width * .3, size.height * (wide ? .5 : .3)), 240.0);
    final children = <Widget>[];
    final won = _won;
    for (final (n, li) in _choices.indexed) {
      final letter = letters[li];
      final normal = Rect.fromCenter(
        center: Offset(size.width * (.2 + .3 * n), size.height * .45),
        width: side,
        height: side,
      );
      final big = math.min(math.min(size.width * .42, size.height * .34), 260.0);
      final winner = Rect.fromCenter(center: Offset(size.width / 2, size.height * .3), width: big, height: big);
      final isWon = won == li;
      final gone = won != null && !isWon;
      final rect = isWon ? winner : normal;
      children.add(AnimatedPositioned(
        key: ValueKey('letters_choice_${_round}_$li'),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutBack,
        left: rect.left,
        top: rect.top,
        width: rect.width,
        height: rect.height,
        child: AnimatedOpacity(
          opacity: gone ? 0 : 1,
          duration: const Duration(milliseconds: 300),
          child: Semantics(
            button: true,
            label: 'Буква ${letter.char}',
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: gone ? null : (_) => unawaited(_tapChoice(li)),
              child: _Drop(
                key: ValueKey('letters_find_drop_${_round}_$li'),
                delay: Duration(milliseconds: 120 * n),
                child: _Wiggle(
                  run: _wiggle[li] ?? 0,
                  child: _Sing(
                    run: isWon ? _singRun : 0,
                    child: _BigLetter(letter: letter, side: rect.width),
                  ),
                ),
              ),
            ),
          ),
        ),
      ));
    }
    final prize = _prize;
    if (prize != null && won != null) {
      final pic = math.min(math.min(size.width * .5, size.height * .34), 260.0);
      final from = Rect.fromCenter(center: Offset(size.width / 2, size.height * .3), width: pic, height: pic);
      final to = Rect.fromCenter(center: Offset(size.width / 2, size.height * .72), width: pic, height: pic * 1.15);
      children.add(_Flight(
        key: ValueKey('letters_prize_$_round'),
        from: from,
        to: to,
        duration: const Duration(milliseconds: 800),
        child: _Picture(word: prize, color: Color(letters[won].color), side: pic),
      ));
    }
    return Stack(clipBehavior: Clip.none, children: children);
  }

  Widget _buildStrip() {
    return Container(
      height: 76,
      color: const Color(0x99FFFFFF),
      child: ListView.builder(
        key: const ValueKey('letters_strip'),
        controller: _strip,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        itemExtent: _chipExtent,
        itemCount: letters.length,
        itemBuilder: (context, i) {
          final letter = letters[i];
          final color = Color(letter.color);
          final on = i == _index;
          return Center(
            child: Semantics(
              button: true,
              selected: on,
              label: 'Буква ${letter.char}',
              excludeSemantics: true,
              child: GestureDetector(
                key: ValueKey('letters_chip_${letter.id}'),
                onTap: () => _showLetter(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: 52,
                  height: 52,
                  margin: EdgeInsets.only(bottom: on ? 8 : 0),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: on ? color : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [BoxShadow(color: color.withValues(alpha: .45), offset: const Offset(0, 3))],
                  ),
                  child: Text(
                    letter.char,
                    style: TextStyle(
                      fontSize: 30,
                      height: 1,
                      fontWeight: FontWeight.w900,
                      color: on ? Colors.white : color,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// The letter itself: big, round, with a darker edge underneath, like a
/// wooden toy letter.
class _BigLetter extends StatelessWidget {
  const _BigLetter({required this.letter, required this.side});

  final Letter letter;
  final double side;

  @override
  Widget build(BuildContext context) {
    final color = Color(letter.color);
    final dark = Color.lerp(color, Colors.black, .35)!;
    return FittedBox(
      child: Text(
        letter.char,
        style: TextStyle(
          fontSize: side,
          height: 1,
          fontWeight: FontWeight.w900,
          color: color,
          shadows: [
            Shadow(color: dark, offset: Offset(0, side * .035)),
            Shadow(color: const Color(0x2A000000), offset: Offset(0, side * .07), blurRadius: side * .05),
          ],
        ),
      ),
    );
  }
}

/// A picture with its word under it, the first letter in the letter's colour.
class _Picture extends StatelessWidget {
  const _Picture({required this.word, required this.color, required this.side});

  final LetterWord word;
  final Color color;
  final double side;

  @override
  Widget build(BuildContext context) {
    final text = word.word;
    // Ы is not where the word starts: colour the letter where it is.
    final at = math.max(0, text.toUpperCase().indexOf('Ы'));
    final style = TextStyle(fontSize: math.max(16, side * .13), fontWeight: FontWeight.w900, color: _ink, height: 1.1);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Expanded(
          child: Image.asset(
            word.picture,
            fit: BoxFit.contain,
            excludeFromSemantics: true,
            errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text.rich(
            TextSpan(style: style, children: [
              TextSpan(text: text.substring(0, at)),
              TextSpan(text: text.substring(at, at + 1), style: TextStyle(color: color)),
              TextSpan(text: text.substring(at + 1)),
            ]),
          ),
        ),
      ],
    );
  }
}

/// Flies a picture out from behind the letter to its place, once, along
/// an arc, growing as it goes.
class _Flight extends StatelessWidget {
  const _Flight({super.key, required this.from, required this.to, required this.duration, required this.child});

  final Rect from, to;
  final Duration duration;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: duration,
      curve: Curves.easeOut,
      builder: (context, t, child) {
        final rect = Rect.lerp(from.deflate(from.shortestSide * .3), to, t)!;
        final lift = 90 * math.sin(math.pi * t);
        final grow = t < .75 ? .3 + .8 * t / .75 : 1.1 - .1 * (t - .75) / .25;
        return Positioned.fromRect(
          rect: rect.translate(0, -lift),
          child: Opacity(
            opacity: (t * 4).clamp(0.0, 1.0),
            child: Transform.scale(scale: grow, child: child),
          ),
        );
      },
      child: child,
    );
  }
}

/// Drops a letter in from above when it first shows.
class _Drop extends StatelessWidget {
  const _Drop({super.key, required this.child, this.delay = Duration.zero});

  final Widget child;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    const fall = Duration(milliseconds: 750);
    final total = delay + fall;
    final start = delay.inMilliseconds / total.inMilliseconds;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: total,
      curve: Interval(start, 1, curve: Curves.elasticOut),
      builder: (context, t, child) => FractionalTranslation(
        translation: Offset(0, -2.5 * (1 - t)),
        child: Opacity(opacity: t.clamp(0.0, 1.0), child: child),
      ),
      child: child,
    );
  }
}

/// The letter "singing": it squashes and stretches while its sound plays.
class _Sing extends StatelessWidget {
  const _Sing({required this.run, required this.child});

  final int run;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: ValueKey(run),
      tween: Tween(begin: run == 0 ? 1 : 0, end: 1),
      duration: _LettersScreenState.singTime,
      builder: (context, t, child) {
        final wave = math.sin(4 * math.pi * t) * (1 - t);
        return Transform(
          alignment: Alignment.bottomCenter,
          transform: Matrix4.diagonal3Values(1 + .1 * wave, 1 - .1 * wave, 1)..rotateZ(.04 * math.sin(3 * math.pi * t) * (1 - t)),
          child: child,
        );
      },
      child: child,
    );
  }
}

/// All the pictures hop, one after another, each time [run] changes.
class _Hop extends StatelessWidget {
  const _Hop({required this.run, required this.delay, required this.child});

  final int run;
  final Duration delay;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const jump = Duration(milliseconds: 450);
    final total = delay + jump;
    final start = delay.inMilliseconds / total.inMilliseconds;
    return TweenAnimationBuilder<double>(
      key: ValueKey(run),
      tween: Tween(begin: run == 0 ? 1 : 0, end: 1),
      duration: total,
      curve: Interval(start, 1),
      builder: (context, t, child) => Transform.translate(offset: Offset(0, -24 * math.sin(math.pi * t)), child: child),
      child: child,
    );
  }
}

/// Rocks a picture or letter once each time [run] changes.
class _Wiggle extends StatelessWidget {
  const _Wiggle({required this.run, required this.child});

  final int run;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: ValueKey(run),
      tween: Tween(begin: run == 0 ? 1 : 0, end: 1),
      duration: const Duration(milliseconds: 700),
      builder: (context, t, child) => Transform.rotate(
        angle: .16 * math.sin(3 * math.pi * t) * (1 - t),
        child: Transform.translate(offset: Offset(0, -16 * math.sin(math.pi * t)), child: child),
      ),
      child: child,
    );
  }
}

/// «Исследовать | Найти», as in the picture scenes.
class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({required this.mode, required this.color, required this.onChanged});

  final LettersMode mode;
  final Color color;
  final ValueChanged<LettersMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(color: _shadow, blurRadius: 8, offset: Offset(0, 2))],
      ),
      child: ToggleButtons(
        key: const ValueKey('letters_mode'),
        isSelected: [mode == LettersMode.explore, mode == LettersMode.find],
        onPressed: (i) => onChanged(i == 0 ? LettersMode.explore : LettersMode.find),
        borderWidth: 0,
        borderRadius: BorderRadius.circular(20),
        selectedColor: Colors.white,
        color: color,
        fillColor: color,
        constraints: const BoxConstraints(minHeight: 44, minWidth: 56),
        children: const [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [Icon(Icons.explore, size: 20), SizedBox(width: 6), Text('Исследовать')],
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [Icon(Icons.search, size: 20), SizedBox(width: 6), Text('Найти')],
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.size,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final double size;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          color: _buttonColor,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: _shadow, blurRadius: 16, offset: Offset(0, 6))],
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
