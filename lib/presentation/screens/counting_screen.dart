import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../audio/counting_voice.dart';
import '../../audio/counting_voice_player.dart';
import '../../domain/counting/counting.dart';
import '../../platform/usage_stats.dart';
import '../monsters/monster_art.dart';

const _paper = Color(0xFFFFF8F0);
const _buttonColor = Color(0xFFFFF0E1);
const _ink = Color(0xFF2B211A);
const _accent = Color(0xFFE8573C);
const _shadow = Color(0x24543410);

/// Where the treats lie on the wall, as shares of the free space above the
/// monster, for each count.
const _layouts = <int, List<Offset>>{
  1: [Offset(.5, .48)],
  2: [Offset(.3, .38), Offset(.7, .58)],
  3: [Offset(.24, .34), Offset(.52, .64), Offset(.78, .3)],
  4: [Offset(.26, .28), Offset(.72, .26), Offset(.3, .7), Offset(.72, .68)],
  5: [Offset(.2, .3), Offset(.5, .2), Offset(.8, .32), Offset(.32, .72), Offset(.68, .7)],
};

/// Where one treat is in its round.
enum _Spot { wall, tray, eaten }

/// The "Счёт" game: a few treats on the kitchen wall and a monster with an
/// empty tray. Each tap puts a treat on the tray and the voice counts — the
/// child's tap is the counting. Once all are on the tray, the number shows
/// big, the monster eats them, and the next monster comes by itself with
/// other treats: no task, no wrong answer, no tap between rounds.
class CountingScreen extends StatefulWidget {
  const CountingScreen({super.key, this.voiceFactory, this.gameFactory});

  /// Makes the sound output; tests pass a fake.
  final CountingVoice Function()? voiceFactory;

  /// Makes the game; tests pass a seeded one.
  final CountingGame Function()? gameFactory;

  @override
  State<CountingScreen> createState() => _CountingScreenState();
}

class _CountingScreenState extends State<CountingScreen> {
  static const flyTime = Duration(milliseconds: 650);
  static const eatTime = Duration(milliseconds: 380);
  static const eatGap = Duration(milliseconds: 220);
  static const hintDelay = Duration(seconds: 5);

  late final CountingVoice _voice = widget.voiceFactory?.call() ?? CountingVoicePlayer();
  late final CountingGame _game = widget.gameFactory?.call() ?? CountingGame();
  final math.Random _random = math.Random();

  late List<_Spot> _spots;
  MonsterPicture _face = MonsterPicture.idle;
  bool _monsterHere = false;
  bool _showNumber = false;
  int _hintRun = 0;
  int _hintAt = -1;

  /// Every pending step of the current round; all cancelled when the round
  /// changes or the screen closes.
  final List<Timer> _timers = [];
  Timer? _hint;

  @override
  void initState() {
    super.initState();
    UsageStats.instance.count('numbers.open');
    _startRound();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _precache();
  }

  @override
  void dispose() {
    _cancelTimers();
    _hint?.cancel();
    _voice.dispose();
    super.dispose();
  }

  void _later(Duration delay, VoidCallback step) {
    _timers.add(Timer(delay, () {
      if (mounted) step();
    }));
  }

  void _cancelTimers() {
    for (final timer in _timers) {
      timer.cancel();
    }
    _timers.clear();
  }

  void _precache() {
    final color = _game.treat.color;
    for (final picture in [MonsterPicture.idle, MonsterPicture.open, MonsterPicture.chomp]) {
      unawaited(precacheImage(AssetImage(monsterPictureAsset(color, picture)), context, onError: (_, __) {}));
    }
    unawaited(precacheImage(AssetImage(_treatAsset(_game.treat)), context, onError: (_, __) {}));
  }

  void _startRound() {
    _spots = List.filled(_game.count, _Spot.wall);
    _face = MonsterPicture.idle;
    _monsterHere = true;
    _showNumber = false;
    _hintAt = -1;
    _voice.playSfx(CountingSfx.pop);
    final intro = _game.intro;
    _later(const Duration(milliseconds: 500), () => unawaited(_voice.say(intro)));
    _armHint();
  }

  void _armHint() {
    _hint?.cancel();
    _hint = Timer(hintDelay, () {
      if (!mounted) return;
      final waiting = [
        for (final (i, spot) in _spots.indexed)
          if (spot == _Spot.wall) i
      ];
      if (waiting.isEmpty) return;
      setState(() {
        _hintAt = waiting[_random.nextInt(waiting.length)];
        _hintRun++;
      });
      _armHint();
    });
  }

  void _tap(int i) {
    if (_spots[i] != _Spot.wall || _game.done) return;
    final line = _game.tap();
    if (line == null) return;
    // Cut the last word short: one tap, one word, right away.
    _voice.stop();
    unawaited(_voice.say(line));
    _voice.playSfx(CountingSfx.boing);
    final counted = _game.counted;
    setState(() {
      _spots[i] = _Spot.tray;
      _face = MonsterPicture.open;
    });
    if (_game.done) {
      _hint?.cancel();
      UsageStats.instance.count('numbers.done.${_game.count}');
      _later(
          flyTime + const Duration(milliseconds: 300),
          () => setState(() {
                _showNumber = true;
                _face = MonsterPicture.idle;
              }));
      _later(flyTime + const Duration(milliseconds: 1700), _eat);
    } else {
      _armHint();
      _later(flyTime, () {
        if (_game.counted == counted) setState(() => _face = MonsterPicture.idle);
      });
    }
  }

  void _eat() {
    setState(() {
      _showNumber = false;
      _face = MonsterPicture.open;
    });
    _voice.playSfx(CountingSfx.chomp);
    final order = [
      for (final (i, spot) in _spots.indexed)
        if (spot == _Spot.tray) i
    ];
    for (final (k, i) in order.indexed) {
      final start = eatGap * k;
      _later(start, () => setState(() => _spots[i] = _Spot.eaten));
      _later(start + eatTime, () => setState(() => _face = MonsterPicture.chomp));
      _later(start + eatTime + const Duration(milliseconds: 180), () {
        setState(() => _face = k == order.length - 1 ? MonsterPicture.idle : MonsterPicture.open);
      });
    }
    final end = eatGap * order.length + const Duration(milliseconds: 600);
    _later(end, () {
      _voice.playSfx(CountingSfx.leave);
      setState(() => _monsterHere = false);
    });
    _later(end + const Duration(milliseconds: 450), () {
      _cancelTimers();
      setState(() {
        _game.next();
        _startRound();
      });
      _precache();
    });
  }

  @override
  Widget build(BuildContext context) {
    // A swipe from the screen edge must not throw a toddler back to the
    // menu; the round back button still works.
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: _paper,
        body: DecoratedBox(
          decoration: const BoxDecoration(
            image: DecorationImage(
              image: AssetImage(monstersBackgroundAsset),
              fit: BoxFit.cover,
              // Pinned to the left: on a narrow phone the sides are cut off, and
              // the kitchen window sits at the picture's left edge.
              alignment: Alignment.bottomLeft,
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Row(
                    children: [
                      _RoundButton(
                        key: const ValueKey('counting_back_button'),
                        icon: Icons.arrow_back_ios_new_rounded,
                        tooltip: 'Назад',
                        size: 56,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
                Expanded(child: LayoutBuilder(builder: (context, c) => _buildStage(c.biggest))),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStage(Size size) {
    final g = _Geometry(size, _game.count);
    final treat = _game.treat;
    final asset = _treatAsset(treat);
    final children = <Widget>[];

    // The monster, behind its tray.
    children.add(Positioned(
      left: g.monster.left,
      top: g.monster.top,
      width: g.monster.width,
      height: g.monster.height,
      child: AnimatedSlide(
        offset: _monsterHere ? Offset.zero : const Offset(0, .35),
        duration: const Duration(milliseconds: 400),
        curve: _monsterHere ? Curves.easeOutBack : Curves.easeIn,
        child: AnimatedOpacity(
          opacity: _monsterHere ? 1 : 0,
          duration: const Duration(milliseconds: 300),
          child: Image.asset(
            monsterPictureAsset(treat.color, _face),
            key: const ValueKey('counting_monster'),
            gaplessPlayback: true,
            excludeFromSemantics: true,
          ),
        ),
      ),
    ));
    children.add(Positioned.fromRect(
      rect: g.tray,
      child: Image.asset(monstersTrayAsset, fit: BoxFit.fill, excludeFromSemantics: true),
    ));

    for (final (i, spot) in _spots.indexed) {
      final wall = g.wallRect(i);
      final slot = g.slotRect(i);
      final mouth = g.mouthRect;
      final Widget picture = Image.asset(asset, fit: BoxFit.contain, excludeFromSemantics: true);
      switch (spot) {
        case _Spot.wall:
          children.add(Positioned.fromRect(
            key: ValueKey('counting_treat_${_game.round}_$i'),
            rect: wall,
            child: Semantics(
              button: true,
              label: treat.one,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (_) => _tap(i),
                child: _Arrive(
                  delay: Duration(milliseconds: 150 * i),
                  child: _Wiggle(run: _hintAt == i ? _hintRun : 0, child: picture),
                ),
              ),
            ),
          ));
        case _Spot.tray:
          children.add(_Flight(
            key: ValueKey('counting_fly_${_game.round}_$i'),
            from: wall,
            to: slot,
            arc: math.max(80, wall.height),
            duration: flyTime,
            child: picture,
          ));
        case _Spot.eaten:
          children.add(_Flight(
            key: ValueKey('counting_eat_${_game.round}_$i'),
            from: slot,
            to: mouth,
            arc: 30,
            duration: eatTime,
            vanish: true,
            child: picture,
          ));
      }
    }

    // The number, once all are on the tray.
    final side = math.min(size.width * .42, 180.0);
    children.add(Positioned(
      left: (size.width - side) / 2,
      top: g.field.top + g.field.height * .44 - side / 2,
      width: side,
      height: side,
      child: IgnorePointer(
        child: AnimatedScale(
          scale: _showNumber ? 1 : .3,
          duration: Duration(milliseconds: _showNumber ? 500 : 250),
          curve: _showNumber ? Curves.elasticOut : Curves.easeIn,
          child: AnimatedOpacity(
            opacity: _showNumber ? 1 : 0,
            duration: const Duration(milliseconds: 200),
            child: Container(
              key: const ValueKey('counting_number'),
              decoration: const BoxDecoration(
                color: _buttonColor,
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: Color(0x33543410), blurRadius: 20, offset: Offset(0, 8))],
              ),
              alignment: Alignment.center,
              child: Text(
                '${_game.count}',
                style: TextStyle(fontSize: side * .72, height: 1, fontWeight: FontWeight.w900, color: _accent),
              ),
            ),
          ),
        ),
      ),
    ));

    return Stack(clipBehavior: Clip.none, children: children);
  }
}

String _treatAsset(CountingTreat treat) => '$monstersArtFolder${treat.color.name}_${treat.kind.fileId}.webp';

/// Where everything sits in the play area.
class _Geometry {
  _Geometry(Size size, this.count) {
    final w = size.width, h = size.height;
    final stage = math.min(h * .4, 340.0);
    final trayWidth = math.min(w * .86, 420.0);
    final trayHeight = trayWidth * 141 / 583;
    tray = Rect.fromLTWH((w - trayWidth) / 2, h - trayHeight - 6, trayWidth, trayHeight);
    final m = math.min(math.min(w * .52, stage * .9), 280.0);
    monster = Rect.fromLTWH((w - m) / 2, tray.top + trayHeight * .55 - m, m, m);
    field = Rect.fromLTWH(0, 0, w, math.max(0, monster.top + m * .1));
    final s = math.min(w, field.height) *
        (count <= 2
            ? .34
            : count == 3
                ? .28
                : .23);
    treatSide = math.min(s, count <= 2 ? 180.0 : 150.0);
    slotSide = math.min(trayWidth * .2, treatSide * .8);
    final mouthSide = m * .12;
    mouthRect = Rect.fromCenter(
      center: Offset(monster.left + m * monsterMouthAt.x, monster.top + m * monsterMouthAt.y),
      width: mouthSide,
      height: mouthSide,
    );
  }

  final int count;
  late final Rect tray, monster, field, mouthRect;
  late final double treatSide, slotSide;

  Rect wallRect(int i) {
    final p = _layouts[count]![i];
    return Rect.fromCenter(
      center: Offset(field.left + field.width * p.dx, field.top + field.height * p.dy),
      width: treatSide,
      height: treatSide,
    );
  }

  Rect slotRect(int i) {
    const gap = 2.0;
    final row = count * slotSide + (count - 1) * gap;
    final left = tray.center.dx - row / 2 + i * (slotSide + gap);
    final bottom = tray.top + tray.height * .6;
    return Rect.fromLTWH(left, bottom - slotSide, slotSide, slotSide);
  }
}

/// A treat jumping from [from] to [to] along an arc, once; with [vanish] it
/// shrinks away at the end (into the monster's mouth).
class _Flight extends StatelessWidget {
  const _Flight({
    super.key,
    required this.from,
    required this.to,
    required this.arc,
    required this.duration,
    required this.child,
    this.vanish = false,
  });

  final Rect from, to;
  final double arc;
  final Duration duration;
  final bool vanish;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: duration,
      curve: Curves.easeInOut,
      builder: (context, t, child) {
        final rect = Rect.lerp(from, to, t)!;
        final lift = arc * math.sin(math.pi * t);
        final opacity = vanish ? (t < .85 ? 1.0 : (1 - (t - .85) / .15).clamp(0.0, 1.0)) : 1.0;
        return Positioned.fromRect(
          rect: rect.translate(0, -lift),
          child: IgnorePointer(child: Opacity(opacity: opacity, child: child)),
        );
      },
      child: child,
    );
  }
}

/// Pops a treat in when its round starts, one after another.
class _Arrive extends StatelessWidget {
  const _Arrive({required this.delay, required this.child});

  final Duration delay;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const grow = Duration(milliseconds: 550);
    final total = delay + grow;
    final start = delay.inMilliseconds / total.inMilliseconds;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: total,
      curve: Interval(start, 1, curve: Curves.elasticOut),
      builder: (context, t, child) => Transform.scale(scale: t, child: child),
      child: child,
    );
  }
}

/// Rocks a treat once each time [run] changes, to invite a tap.
class _Wiggle extends StatelessWidget {
  const _Wiggle({required this.run, required this.child});

  final int run;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: ValueKey(run),
      tween: Tween(begin: run == 0 ? 1 : 0, end: 1),
      duration: const Duration(milliseconds: 900),
      builder: (context, t, child) => Transform.rotate(
        angle: .18 * math.sin(3 * math.pi * t) * (1 - t),
        child: Transform.scale(scale: 1 + .06 * math.sin(math.pi * t), child: child),
      ),
      child: child,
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
