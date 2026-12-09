import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../audio/opposites_voice.dart';
import '../../domain/opposites/opposites.dart';
import 'opposite_art.dart';

/// What a stage needs from the game screen: a voice, and a way to tell it
/// which word was just said.
class StageHooks {
  const StageHooks({required this.voice, required this.onWord});

  final OppositesVoice voice;

  /// Called with [OppositeSide.id] each time a word is said.
  final void Function(String sideId) onWord;

  void say(String sideId, {List<VoiceClip> before = const []}) {
    unawaited(voice.say(VoiceLine([...before, OppositePhrases.word(oppositeSide(sideId))])));
    onWord(sideId);
  }
}

/// The playground for [pairId]: one thing the child changes, tap by tap,
/// from one end of the pair to the other.
Widget oppositeStage(String pairId, StageHooks hooks) => switch (pairId) {
      'speed' => _SpeedStage(hooks),
      'length' => _TrainStage(hooks),
      'height' => _TreeStage(hooks),
      'basket' => _BasketStage(hooks),
      'temperature' => _CupStage(hooks),
      'kennel' => _KennelStage(hooks),
      'sleep' => _CatStage(hooks),
      'time' => _DayNightStage(hooks),
      'balloon' => _BalloonStage(hooks),
      _ => const SizedBox.shrink(),
    };

/// Every stage is laid out on this square board, scaled to fit.
const _side = 240.0;

/// A tappable square board of [_side] points, fitted into the space given.
class _Board extends StatelessWidget {
  const _Board({required this.children, this.onTap});

  final List<Widget> children;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Center(
        child: FittedBox(
          child: SizedBox(
            width: _side,
            height: _side,
            child: Stack(clipBehavior: Clip.none, children: children),
          ),
        ),
      ),
    );
  }
}

Widget _at(Rect rect, Widget child) => Positioned.fromRect(rect: rect, child: child);

/// A timer that dies with its stage.
mixin _Timers<T extends StatefulWidget> on State<T> {
  final Set<Timer> _timers = {};

  void after(int milliseconds, VoidCallback action) {
    late final Timer timer;
    timer = Timer(Duration(milliseconds: milliseconds), () {
      _timers.remove(timer);
      if (mounted) action();
    });
    _timers.add(timer);
  }

  void cancelTimers() {
    for (final timer in _timers) {
      timer.cancel();
    }
    _timers.clear();
  }

  @override
  void dispose() {
    cancelTimers();
    super.dispose();
  }
}

// ------------------------------------------------------- fast and slow

class _SpeedStage extends StatefulWidget {
  const _SpeedStage(this.hooks);

  final StageHooks hooks;

  @override
  State<_SpeedStage> createState() => _SpeedStageState();
}

class _SpeedStageState extends State<_SpeedStage> with TickerProviderStateMixin {
  late final AnimationController _car = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300));
  late final AnimationController _snail =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 3000));

  @override
  void dispose() {
    _car.dispose();
    _snail.dispose();
    super.dispose();
  }

  /// Off to the right edge and back in from the left.
  static double _dash(double t) {
    if (t == 0 || t == 1) return 0;
    return t < .45 ? 300 * math.pow(t / .45, 2).toDouble() : -300 * math.pow(1 - (t - .45) / .55, 2).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    return _Board(children: [
      _at(
        const Rect.fromLTRB(20, 6, 220, 112),
        GestureDetector(
          key: const ValueKey('opposites_car'),
          onTap: () {
            _car.forward(from: 0);
            widget.hooks.say('fast');
          },
          child: AnimatedBuilder(
            animation: _car,
            builder: (context, child) => Transform.translate(offset: Offset(_dash(_car.value), 0), child: child),
            child: OppositeArt.image('car'),
          ),
        ),
      ),
      _at(
        const Rect.fromLTRB(30, 128, 210, 234),
        GestureDetector(
          key: const ValueKey('opposites_snail'),
          onTap: () {
            _snail.forward(from: 0);
            widget.hooks.say('slow');
          },
          child: AnimatedBuilder(
            animation: _snail,
            builder: (context, child) =>
                Transform.translate(offset: Offset(26 * math.sin(math.pi * _snail.value), 0), child: child),
            child: OppositeArt.image('snail'),
          ),
        ),
      ),
    ]);
  }
}

// ------------------------------------------------------- short and long

class _TrainStage extends StatefulWidget {
  const _TrainStage(this.hooks);

  final StageHooks hooks;

  @override
  State<_TrainStage> createState() => _TrainStageState();
}

class _TrainStageState extends State<_TrainStage> with TickerProviderStateMixin, _Timers {
  static const _engine = Size(66, 50), _wagon = Size(64, 36), _overlap = 7.0, _ground = 196.0, _x0 = 4.0;
  static const _colours = ['wagon_green', 'wagon_blue', 'wagon_pink'];

  late final AnimationController _coupling =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 350), value: 1);
  late final AnimationController _roll = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));

  /// The train starts short, with one wagon.
  int _wagons = 1;

  @override
  void dispose() {
    _coupling.dispose();
    _roll.dispose();
    super.dispose();
  }

  Future<void> _tap() async {
    if (_roll.isAnimating) return;
    if (_wagons == _colours.length) {
      // The whole long train drives off to the left, and a short one
      // comes in from the right.
      widget.hooks.voice.play(OppositeSound.boing);
      var swapped = false;
      void swap() {
        if (!swapped && _roll.value >= .5) {
          swapped = true;
          setState(() => _wagons = 1);
        }
      }

      _roll.addListener(swap);
      await _roll.forward(from: 0);
      _roll.removeListener(swap);
      if (!mounted) return;
      _roll.value = 0;
      widget.hooks.say('short');
      return;
    }
    setState(() => _wagons++);
    widget.hooks.voice.play(OppositeSound.pop);
    _coupling.forward(from: 0);
    if (_wagons == _colours.length) after(400, () => widget.hooks.say('long'));
  }

  /// How far the train is from its place: off to the left, then in from the right.
  double get _driven {
    final t = _roll.value;
    if (t == 0 || t == 1) return 0;
    return t < .5 ? -320 * math.pow(t / .5, 2).toDouble() : 320 * math.pow(1 - (t - .5) / .5, 2).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    return _Board(
      onTap: _tap,
      children: [
        Positioned(
          left: 0,
          right: 0,
          top: _ground - 1,
          height: 3,
          child: const ColoredBox(color: Color(0xFFB08A63)),
        ),
        AnimatedBuilder(
          animation: Listenable.merge([_coupling, _roll]),
          builder: (context, _) => Transform.translate(
            offset: Offset(_driven, 0),
            child: Stack(clipBehavior: Clip.none, children: [
              for (var i = _wagons - 1; i >= 0; i--)
                _at(
                  Rect.fromLTWH(
                    _x0 +
                        _engine.width -
                        _overlap +
                        i * (_wagon.width - _overlap) +
                        (i == _wagons - 1 ? 120 * (1 - Curves.easeOut.transform(_coupling.value)) : 0),
                    _ground - _wagon.height,
                    _wagon.width,
                    _wagon.height,
                  ),
                  OppositeArt.image(_colours[i]),
                ),
              _at(Rect.fromLTWH(_x0, _ground - _engine.height, _engine.width, _engine.height),
                  OppositeArt.image('train_engine')),
            ]),
          ),
        ),
      ],
    );
  }
}

// ------------------------------------------------------- low and tall

class _TreeStage extends StatefulWidget {
  const _TreeStage(this.hooks);

  final StageHooks hooks;

  @override
  State<_TreeStage> createState() => _TreeStageState();
}

class _TreeStageState extends State<_TreeStage> {
  /// The tree's height after each tap, as a share of the tallest. It starts
  /// as a low sapling and grows tap by tap; the next tap brings back a low one.
  static const _heights = [.36, .55, .75, 1.0];
  static const _rect = Rect.fromLTRB(46, 4, 194, 228);

  /// The painted stages used, with how tall each one is drawn on the shared
  /// canvas (pixels), and the height at which each one takes over.
  static const _frames = [('tree_3', 721.0), ('tree_4', 884.0), ('tree_5', 1091.0)];
  static const _switches = [.62, .86];
  static const _blend = .07;

  int _stage = 0;

  void _tap() {
    setState(() => _stage = (_stage + 1) % _heights.length);
    if (_stage == _heights.length - 1) {
      widget.hooks.say('tall');
    } else if (_stage == 0) {
      widget.hooks.say('low');
    } else {
      widget.hooks.voice.play(OppositeSound.pop);
    }
  }

  /// How much of frame [i] shows at height [h]: neighbours cross-fade
  /// around each switch.
  static double _weight(int i, double h) {
    double up(double at) => ((h - (at - _blend)) / (2 * _blend)).clamp(0.0, 1.0);
    final from = i == 0 ? 1.0 : up(_switches[i - 1]);
    final to = i == _frames.length - 1 ? 0.0 : up(_switches[i]);
    return (from - to).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    return _Board(onTap: _tap, children: [
      _at(
        _rect,
        TweenAnimationBuilder<double>(
          tween: Tween(end: _heights[_stage]),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeOutCubic,
          builder: (context, h, _) => Stack(fit: StackFit.expand, children: [
            for (var i = 0; i < _frames.length; i++)
              if (_weight(i, h) > 0)
                Opacity(
                  opacity: _weight(i, h),
                  child: Transform.scale(
                    // Grows up from its roots, which stay put on the ground.
                    scale: h * _frames.last.$2 / _frames[i].$2,
                    alignment: Alignment.bottomCenter,
                    child: OppositeArt.image(_frames[i].$1),
                  ),
                ),
          ]),
        ),
      ),
    ]);
  }
}

// ------------------------------------------------------- empty and full

class _BasketStage extends StatefulWidget {
  const _BasketStage(this.hooks);

  final StageHooks hooks;

  @override
  State<_BasketStage> createState() => _BasketStageState();
}

class _BasketStageState extends State<_BasketStage> with TickerProviderStateMixin {
  static const _full = 6;

  /// Where the apples land, one per tap: three sink into the basket, two lie
  /// on them and the last one tops the heap above the rim.
  static const _spots = [
    Offset(84, 146),
    Offset(156, 146),
    Offset(120, 150),
    Offset(102, 124),
    Offset(140, 124),
    Offset(121, 102),
  ];
  static const _apple = 44.0;
  static const _basket = Rect.fromLTRB(30, 40, 210, 230);

  late final AnimationController _throw = AnimationController(vsync: this, duration: const Duration(milliseconds: 450));
  late final AnimationController _tip = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200));
  int _apples = 0;

  @override
  void dispose() {
    _throw.dispose();
    _tip.dispose();
    super.dispose();
  }

  Future<void> _tap() async {
    if (_throw.isAnimating || _tip.isAnimating) return;
    if (_apples == _full) {
      widget.hooks.voice.play(OppositeSound.boing);
      var emptied = false;
      void empty() {
        if (!emptied && _tip.value >= _spill) {
          emptied = true;
          setState(() => _apples = 0);
        }
      }

      _tip.addListener(empty);
      await _tip.forward(from: 0);
      _tip.removeListener(empty);
      if (!mounted) return;
      _tip.value = 0;
      widget.hooks.say('empty');
      return;
    }
    await _throw.forward(from: 0);
    if (!mounted) return;
    _throw.value = 0;
    setState(() => _apples++);
    if (_apples == _full) {
      widget.hooks.voice.play(OppositeSound.clap);
      widget.hooks.say('full');
    } else {
      widget.hooks.voice.play(OppositeSound.pop);
    }
  }

  /// The basket leans over its bottom right corner and slides left a little,
  /// so that the apples pour out towards the middle of the board.
  static const _pivot = Offset(200, 228);
  static const _maxTilt = 1.1;
  static const _shift = 70.0;
  static const _spill = .28;
  static const _ground = 214.0;

  static double _tilt(double t) {
    if (t == 0 || t == 1) return 0;
    if (t < _spill) return _maxTilt * Curves.easeOut.transform(t / _spill);
    if (t < .72) return _maxTilt;
    return _maxTilt * (1 - Curves.easeInOut.transform((t - .72) / .28));
  }

  /// Where [spot] is once the basket is fully tipped.
  static Offset _tipped(Offset spot) {
    final d = spot - _pivot;
    final c = math.cos(_maxTilt), s = math.sin(_maxTilt);
    return _pivot + Offset(d.dx * c - d.dy * s, d.dx * s + d.dy * c) - const Offset(_shift, 0);
  }

  /// Apple [i] at tip progress [t]: it drops, bounces once and rolls right.
  Widget _tumbling(int i, double t) {
    const gravity = 1100.0, seconds = 2.2;
    final start = _tipped(_spots[i]);
    final order = _full - 1 - i; // the top of the heap pours out first
    final sec = math.max(0.0, (t - _spill - order * .05) * seconds);
    final vx = 80.0 + 18 * order;
    final x = start.dx + vx * sec;
    final drop = math.max(1.0, _ground - start.dy);
    final fall = math.sqrt(2 * drop / gravity);
    double y;
    if (sec < fall) {
      y = start.dy + gravity * sec * sec / 2;
    } else {
      final up = gravity * fall * .3, s2 = sec - fall;
      y = _ground - math.max(0.0, up * s2 - gravity * s2 * s2 / 2);
    }
    return _at(
      Rect.fromCenter(center: Offset(x, y), width: _apple, height: _apple),
      Transform.rotate(angle: (x - start.dx) / (_apple / 2), child: OppositeArt.image('apple')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _Board(onTap: _tap, children: [
      AnimatedBuilder(
        animation: _tip,
        builder: (context, child) {
          final tilt = _tilt(_tip.value);
          return Transform.translate(
            offset: Offset(-_shift * tilt / _maxTilt, 0),
            child: Transform.rotate(
              angle: tilt,
              origin: _pivot - const Offset(_side / 2, _side / 2),
              child: Stack(clipBehavior: Clip.none, children: [
                _at(_basket, OppositeArt.image('basket_empty')),
                for (var i = 0; i < _apples; i++)
                  _at(Rect.fromCenter(center: _spots[i], width: _apple, height: _apple), OppositeArt.image('apple')),
                // The front of the basket hides the bottoms of the apples inside.
                _at(_basket, OppositeArt.image('basket_front')),
              ]),
            ),
          );
        },
      ),
      // Apples tumbling out of the tipped basket and rolling away.
      AnimatedBuilder(
        animation: _tip,
        builder: (context, _) {
          final t = _tip.value;
          if (t < _spill || t == 1) return const SizedBox.shrink();
          final fade = t < .8 ? 1.0 : (1 - (t - .8) / .2).clamp(0.0, 1.0);
          return Opacity(
            opacity: fade,
            child: Stack(clipBehavior: Clip.none, children: [
              for (var i = 0; i < _full; i++) _tumbling(i, t),
            ]),
          );
        },
      ),
      AnimatedBuilder(
        animation: _throw,
        builder: (context, _) {
          final t = _throw.value;
          if (t == 0 || _apples >= _full) return const SizedBox.shrink();
          final target = _spots[_apples];
          final x = 20 + (target.dx - 20) * t;
          final y = -20 + (target.dy + 20) * t - 70 * math.sin(math.pi * t);
          return _at(Rect.fromCenter(center: Offset(x, y), width: _apple, height: _apple), OppositeArt.image('apple'));
        },
      ),
    ]);
  }
}

// ------------------------------------------------------- hot and cold

class _CupStage extends StatefulWidget {
  const _CupStage(this.hooks);

  final StageHooks hooks;

  @override
  State<_CupStage> createState() => _CupStageState();
}

class _CupStageState extends State<_CupStage> with TickerProviderStateMixin {
  /// Ice cubes it takes to make the tea cold.
  static const _cold = 3;

  /// The cup pictures (hot and cold, one canvas) and where the steam rises.
  static const _cup = Rect.fromLTRB(10, 90, 230, 232);
  static const _steamRect = Rect.fromLTRB(84, 6, 150, 96);
  static const _cube = 24.0;

  /// Where each cube settles on the tea, as in the cold picture.
  static const _spots = [Offset(87, 126), Offset(119, 136), Offset(138, 120)];

  late final AnimationController _steam = AnimationController(vsync: this, duration: const Duration(seconds: 3))
    ..repeat();
  late final AnimationController _drop = AnimationController(vsync: this, duration: const Duration(milliseconds: 450));
  late final AnimationController _melt = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));
  int _cubes = 0;

  @override
  void dispose() {
    _steam.dispose();
    _drop.dispose();
    _melt.dispose();
    super.dispose();
  }

  Future<void> _tap() async {
    if (_drop.isAnimating || _melt.isAnimating) return;
    if (_cubes == _cold) {
      // The ice melts away and the tea steams again.
      widget.hooks.voice.play(OppositeSound.boing);
      await _melt.forward(from: 0);
      if (!mounted) return;
      _melt.value = 0;
      setState(() => _cubes = 0);
      widget.hooks.say('hot');
      return;
    }
    await _drop.forward(from: 0);
    if (!mounted) return;
    _drop.value = 0;
    setState(() => _cubes++);
    widget.hooks.voice.play(OppositeSound.pop);
    if (_cubes == _cold) widget.hooks.say('cold');
  }

  @override
  Widget build(BuildContext context) {
    return _Board(onTap: _tap, children: [
      Positioned.fill(
        child: AnimatedBuilder(
          animation: Listenable.merge([_steam, _drop, _melt]),
          builder: (context, _) {
            final melt = _melt.value;
            final cubes = _cubes.toDouble();
            // How hot it looks: full steam with no ice, none once it is cold,
            // and back as the ice melts.
            final heat = _cubes == _cold ? melt : 1 - cubes / _cold;
            final frost = _cubes == _cold ? 1 - melt : 0.0;
            final wave = _steam.value * math.pi * 2;
            Widget cube(Offset at, double size) => Positioned(
                  left: at.dx - _cube * size / 2,
                  top: at.dy - _cube * size / 2,
                  width: _cube * size,
                  height: _cube * size,
                  child: OppositeArt.image('ice_cube', alignment: Alignment.center),
                );
            return Stack(children: [
              _at(_cup, OppositeArt.image('cup_hot')),
              _at(_cup, Opacity(opacity: frost, child: OppositeArt.image('cup_cold'))),
              // Cubes floating in the tea, until the cold picture shows its own.
              if (_cubes < _cold)
                for (var i = 0; i < _cubes; i++) cube(_spots[i], 1),
              if (_drop.value > 0)
                cube(
                  Offset(_spots[_cubes].dx, -20 + (_spots[_cubes].dy + 20) * Curves.easeIn.transform(_drop.value)),
                  1,
                ),
              // Steam drifting up and swaying, thinner with every cube.
              if (heat > .01)
                Positioned.fromRect(
                  rect: _steamRect.shift(Offset(4 * math.sin(wave), -6 * _steam.value)),
                  child: Opacity(
                    opacity: (heat * (.75 + .25 * math.sin(wave))).clamp(0.0, 1.0),
                    child: OppositeArt.image('steam'),
                  ),
                ),
            ]);
          },
        ),
      ),
    ]);
  }
}

// ------------------------------------------------------- inside and outside

class _KennelStage extends StatefulWidget {
  const _KennelStage(this.hooks);

  final StageHooks hooks;

  @override
  State<_KennelStage> createState() => _KennelStageState();
}

class _KennelStageState extends State<_KennelStage> with TickerProviderStateMixin {
  /// The kennel pictures share one canvas, 1219×766 from (7, 275), drawn
  /// here [_k] board points to the pixel with its foot on the ground.
  static const _k = 240 / 1219;
  static Rect _canvas(double l, double t, double r, double b) =>
      Rect.fromLTRB((l - 7) * _k, 77 + (t - 275) * _k, (r - 7) * _k, 77 + (b - 275) * _k);

  static final _kennel = _canvas(7, 275, 1226, 1041);
  static final _sitting = _canvas(751, 606, 1226, 1032);
  static final _jumping = _canvas(731, 500, 1214, 933);
  static final _door = _canvas(312, 780, 312, 780).topLeft;

  /// The puppy trots to the door, then its tail shows in the door.
  late final AnimationController _in = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));

  /// It jumps out of the door to its place.
  late final AnimationController _out = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));

  /// outside → going in → peeking (tail out) → inside → jumping out → outside.
  _Kennel _state = _Kennel.outside;

  @override
  void dispose() {
    _in.dispose();
    _out.dispose();
    super.dispose();
  }

  Future<void> _tap() async {
    switch (_state) {
      case _Kennel.outside:
        setState(() => _state = _Kennel.goingIn);
        await _in.forward(from: 0);
        if (!mounted) return;
        setState(() => _state = _Kennel.tail);
        await Future<void>.delayed(const Duration(milliseconds: 450));
        if (!mounted) return;
        setState(() => _state = _Kennel.inside);
        widget.hooks.voice.play(OppositeSound.pop);
        widget.hooks.say('inside');
      case _Kennel.inside:
        widget.hooks.voice.play(OppositeSound.bark);
        setState(() => _state = _Kennel.jumping);
        await _out.forward(from: 0);
        if (!mounted) return;
        setState(() => _state = _Kennel.outside);
        widget.hooks.say('outside');
      case _Kennel.goingIn || _Kennel.tail || _Kennel.jumping:
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final kennel = switch (_state) {
      _Kennel.tail => 'kennel_peek',
      _Kennel.inside => 'kennel_out',
      _ => 'kennel_empty',
    };
    return _Board(onTap: _tap, children: [
      _at(_kennel, OppositeArt.image(kennel)),
      if (_state == _Kennel.outside) _at(_sitting, OppositeArt.image('puppy_walk')),
      if (_state == _Kennel.goingIn)
        AnimatedBuilder(
          animation: _in,
          builder: (context, child) {
            final t = Curves.easeIn.transform(_in.value);
            final shift = (_door - _sitting.center) * t;
            final trot = -6 * math.sin(_in.value * math.pi * 4).abs();
            return Positioned.fromRect(
              rect: _sitting.shift(shift + Offset(0, trot)),
              child: Opacity(
                opacity: (1 - (_in.value - .7) / .3).clamp(0.0, 1.0),
                child: Transform.scale(scale: 1 - .4 * t, child: child),
              ),
            );
          },
          child: OppositeArt.image('puppy_walk'),
        ),
      if (_state == _Kennel.jumping)
        AnimatedBuilder(
          animation: _out,
          builder: (context, child) {
            final t = Curves.easeOut.transform(_out.value);
            final shift = (_door - _jumping.center) * (1 - t);
            final hop = -60 * math.sin(_out.value * math.pi);
            return Positioned.fromRect(
              rect: _jumping.shift(shift + Offset(0, hop)),
              child: Transform.scale(scale: .6 + .4 * t, child: child),
            );
          },
          child: OppositeArt.image('puppy_jump'),
        ),
    ]);
  }
}

enum _Kennel { outside, goingIn, tail, inside, jumping }

// ------------------------------------------------------- asleep and awake

class _CatStage extends StatefulWidget {
  const _CatStage(this.hooks);

  final StageHooks hooks;

  @override
  State<_CatStage> createState() => _CatStageState();
}

class _CatStageState extends State<_CatStage> with TickerProviderStateMixin, _Timers {
  /// How long the cat stays up with nobody playing.
  static const _awakeFor = 5000;

  late final AnimationController _zzz = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600))
    ..repeat();
  bool _awake = false;
  int _hops = 0;

  @override
  void dispose() {
    _zzz.dispose();
    super.dispose();
  }

  void _tap() {
    cancelTimers();
    if (!_awake) {
      setState(() {
        _awake = true;
        _hops++;
      });
      widget.hooks.say('awake', before: const [OppositePhrases.meow]);
    } else {
      setState(() => _hops++);
      unawaited(widget.hooks.voice.say(const VoiceLine([OppositePhrases.meow])));
    }
    after(_awakeFor, () {
      setState(() => _awake = false);
      widget.hooks.say('asleep');
    });
  }

  @override
  Widget build(BuildContext context) {
    return _Board(onTap: _tap, children: [
      if (_awake)
        _at(
          const Rect.fromLTRB(60, 14, 180, 226),
          TweenAnimationBuilder<double>(
            key: ValueKey('hop_$_hops'),
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 500),
            builder: (context, t, child) =>
                Transform.translate(offset: Offset(0, -26 * math.sin(math.pi * t)), child: child),
            child: OppositeArt.image('cat_awake'),
          ),
        )
      else ...[
        _at(const Rect.fromLTRB(24, 96, 196, 226), OppositeArt.image('cat_asleep')),
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _zzz,
            builder: (context, _) => CustomPaint(painter: ZzzPainter(_zzz.value)),
          ),
        ),
      ],
    ]);
  }
}

// ------------------------------------------------------- day and night

class _DayNightStage extends StatefulWidget {
  const _DayNightStage(this.hooks);

  final StageHooks hooks;

  @override
  State<_DayNightStage> createState() => _DayNightStageState();
}

class _DayNightStageState extends State<_DayNightStage> with SingleTickerProviderStateMixin {
  /// The picture is painted on an 800 px square; [_frame] holds it on the board.
  static const _frame = Rect.fromLTRB(10, 10, 230, 230);
  static const _scale = 220 / 800;

  /// Where the sun and the moon hang when it is their time, in picture pixels.
  static const _sunNoon = Offset(630, 140), _moonNoon = Offset(617, 122);

  /// They rise from behind the hill on the left and set behind it on the right.
  static const _rise = Offset(100, 820), _riseBend = Offset(170, 260);
  static const _set = Offset(760, 820), _setBend = Offset(800, 240);

  /// The sun's picture is 333×266 with its middle at (163, 140); the moon's is
  /// 208×208.
  static const _sunSize = Size(333, 266), _sunMiddle = Offset(163, 140);
  static const _moonSize = Size(208, 208), _moonMiddle = Offset(104, 104);

  late final AnimationController _turn = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600))
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) widget.hooks.say(_day ? 'day' : 'night');
    });

  /// Where it is going (or has got to).
  bool _day = true;

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  void _tap() {
    if (_turn.isAnimating) return;
    setState(() => _day = !_day);
    _turn.forward(from: 0);
  }

  static Offset _bezier(Offset a, Offset bend, Offset b, double t) =>
      a * ((1 - t) * (1 - t)) + bend * (2 * t * (1 - t)) + b * (t * t);

  /// Progress of the body setting, then of the body rising.
  static double _setting(double t) => Curves.easeIn.transform((t / .55).clamp(0.0, 1.0));
  static double _rising(double t) => Curves.easeOut.transform(((t - .45) / .55).clamp(0.0, 1.0));

  Widget _body(String name, Size size, Offset middle, Offset at) => Positioned(
        left: (at.dx - middle.dx) * _scale,
        top: (at.dy - middle.dy) * _scale,
        width: size.width * _scale,
        height: size.height * _scale,
        child: OppositeArt.image(name, alignment: Alignment.center),
      );

  @override
  Widget build(BuildContext context) {
    return _Board(onTap: _tap, children: [
      _at(
        _frame,
        ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: AnimatedBuilder(
            animation: _turn,
            builder: (context, _) {
              final t = _turn.isAnimating ? _turn.value : 1.0;
              // How dark it is: 0 by day, 1 at night.
              final dusk = Curves.easeInOut.transform(((t - .25) / .5).clamp(0.0, 1.0));
              final dark = _day ? 1 - dusk : dusk;
              final going = _bezier(_day ? _moonNoon : _sunNoon, _setBend, _set, _setting(t));
              final coming = _bezier(_rise, _riseBend, _day ? _sunNoon : _moonNoon, _rising(t));
              final sunAt = _day ? coming : going, moonAt = _day ? going : coming;
              return Stack(clipBehavior: Clip.hardEdge, children: [
                Positioned.fill(child: Image.asset(OppositeArt.asset('sky_day'), fit: BoxFit.cover)),
                Positioned.fill(
                  child: Opacity(opacity: dark, child: Image.asset(OppositeArt.asset('sky_night'), fit: BoxFit.cover)),
                ),
                // The day's cloud melts into the night.
                Positioned.fill(
                  child: Opacity(opacity: 1 - dark, child: Image.asset(OppositeArt.asset('cloud'), fit: BoxFit.cover)),
                ),
                _body('sun', _sunSize, _sunMiddle, sunAt),
                _body('moon', _moonSize, _moonMiddle, moonAt),
                Positioned.fill(child: Image.asset(OppositeArt.asset('land_day'), fit: BoxFit.cover)),
                Positioned.fill(
                  child: Opacity(opacity: dark, child: Image.asset(OppositeArt.asset('land_night'), fit: BoxFit.cover)),
                ),
              ]);
            },
          ),
        ),
      ),
    ]);
  }
}

// ------------------------------------------------------- small and big

class _BalloonStage extends StatefulWidget {
  const _BalloonStage(this.hooks);

  final StageHooks hooks;

  @override
  State<_BalloonStage> createState() => _BalloonStageState();
}

class _BalloonStageState extends State<_BalloonStage> with TickerProviderStateMixin {
  /// balloon_1 (limp) … balloon_3 (blown up), on one canvas with the knot in
  /// one place: 51% across and 77% down.
  static const _rect = Rect.fromLTRB(42, 2, 198, 236);
  static const _knot = Alignment(.01, .54);

  /// How tall each balloon's body is, to grow one frame out of the last.
  static const _bodies = [337.0, 444.0, 837.0];

  /// One puff of air: the balloon swells from the last size and wobbles.
  late final AnimationController _puff = AnimationController(vsync: this, duration: const Duration(milliseconds: 650));
  late final AnimationController _burst = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
  int _size = 0;
  double _from = 1;

  @override
  void dispose() {
    _puff.dispose();
    _burst.dispose();
    super.dispose();
  }

  void _grow(int size, double from) {
    setState(() {
      _size = size;
      _from = from;
    });
    _puff.forward(from: 0);
  }

  Future<void> _tap() async {
    if (_burst.isAnimating) return;
    if (_size == _bodies.length - 1) {
      widget.hooks.voice.play(OppositeSound.pop);
      setState(() => _size = -1);
      await _burst.forward(from: 0);
      if (!mounted) return;
      _burst.value = 0;
      _grow(0, .3);
      widget.hooks.say('small');
      return;
    }
    _grow(_size + 1, _bodies[_size] / _bodies[_size + 1]);
    if (_size == _bodies.length - 1) widget.hooks.say('big');
  }

  @override
  Widget build(BuildContext context) {
    return _Board(onTap: _tap, children: [
      if (_size >= 0)
        _at(
          _rect,
          AnimatedBuilder(
            animation: _puff,
            builder: (context, child) {
              final t = _puff.isAnimating ? _puff.value : 1.0;
              final grow = _from + (1 - _from) * Curves.easeOutBack.transform(t);
              // A wobble that dies away: wider and shorter, then the other way.
              final squash = math.sin(t * math.pi * 3) * (1 - t) * .07;
              return Transform(
                alignment: _knot,
                transform: Matrix4.diagonal3Values(grow * (1 + squash), grow * (1 - squash), 1),
                child: child,
              );
            },
            child: KeyedSubtree(key: ValueKey('balloon_$_size'), child: OppositeArt.image('balloon_${_size + 1}')),
          ),
        ),
      if (_size < 0)
        _at(
          _rect,
          AnimatedBuilder(
            animation: _burst,
            builder: (context, child) => Opacity(
              opacity: (1 - _burst.value).clamp(0.0, 1.0),
              child: Transform.scale(scale: .9 + .3 * _burst.value, alignment: _knot, child: child),
            ),
            child: OppositeArt.image('balloon_pop'),
          ),
        ),
    ]);
  }
}
