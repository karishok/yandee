import 'dart:async';

import 'package:flutter/material.dart';

import '../../domain/models/scene_object.dart';
import '../../domain/modes/tap_reaction.dart';
import 'object_reaction_geometry.dart';

/// What the eye sees of a touch: laid over a scene's picture, it makes the
/// touched object's piece of that picture hop (or wobble, or hop among
/// stars — see [TapReaction]). The piece is the picture itself, cut along
/// the object's outline and drawn again on top; the original stays put
/// underneath.
///
/// Purely visual — it never takes part in hit-testing, so the picture's
/// own pointer handling goes on through it.
class ObjectReactions extends StatefulWidget {
  const ObjectReactions({
    super.key,
    required this.reactions,
    required this.picture,
    required this.resetOn,
  });

  /// The reactions to show, as they happen.
  final Stream<ObjectReaction> reactions;

  /// The picture being shown, which the pieces are cut from. It fills this
  /// widget, exactly as it fills the scene underneath.
  final ImageProvider picture;

  /// Whatever the running reactions belong to — the mode, the picture.
  /// When it changes they are dropped: a hop must not carry on over a
  /// different picture or into a different game.
  final Object resetOn;

  @override
  State<ObjectReactions> createState() => _ObjectReactionsState();
}

class _ObjectReactionsState extends State<ObjectReactions> with TickerProviderStateMixin {
  // The reactions on screen, by the piece that moves: the outline (objects
  // sharing one move as one piece) or, for an object without one, its id.
  final Map<Object, _Running> _running = {};
  StreamSubscription<ObjectReaction>? _subscription;

  @override
  void initState() {
    super.initState();
    _subscription = widget.reactions.listen(_start);
  }

  @override
  void didUpdateWidget(ObjectReactions oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reactions != oldWidget.reactions) {
      _subscription?.cancel();
      _subscription = widget.reactions.listen(_start);
    }
    if (widget.resetOn != oldWidget.resetOn) _stopAll();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _stopAll();
    super.dispose();
  }

  void _start(ObjectReaction event) {
    final Object piece = event.object.outline ?? event.object.id;
    final controller = AnimationController(vsync: this, duration: reactionDuration(event.reaction));
    setState(() {
      // A piece already moving starts over with the new reaction.
      _running.remove(piece)?.controller.dispose();
      _running[piece] = _Running(event.object, event.reaction, controller);
    });
    controller.forward().whenCompleteOrCancel(() {
      // Replaced or dropped meanwhile: whoever did that disposed of it.
      if (!mounted || _running[piece]?.controller != controller) return;
      setState(() => _running.remove(piece));
      controller.dispose();
    });
  }

  void _stopAll() {
    for (final running in _running.values) {
      running.controller.dispose();
    }
    _running.clear();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          return Stack(
            fit: StackFit.expand,
            // A hop near the picture's edge, and its stars, may reach past it.
            clipBehavior: Clip.none,
            children: [
              for (final running in _running.values)
                _ReactionView(
                  key: ValueKey('object_reaction_${running.object.id}'),
                  running: running,
                  size: size,
                  picture: widget.picture,
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Running {
  const _Running(this.object, this.reaction, this.controller);

  final SceneObject object;
  final TapReaction reaction;
  final AnimationController controller;
}

class _ReactionView extends StatelessWidget {
  const _ReactionView({super.key, required this.running, required this.size, required this.picture});

  final _Running running;
  final Size size;
  final ImageProvider picture;

  static const _gold = Color(0xFFFFC928);

  @override
  Widget build(BuildContext context) {
    final path = reactionPiecePath(running.object, size);
    final bounds = path.getBounds();
    final controller = running.controller;
    return AnimatedBuilder(
      animation: controller,
      // The cut-out itself never changes while it moves.
      child: ClipPath(
        clipper: _PieceClipper(path),
        child: Image(
          image: picture,
          width: size.width,
          height: size.height,
          fit: BoxFit.fill,
          excludeFromSemantics: true,
          // A picture that will not load is the main picture's to show; the
          // piece just stays out of sight.
          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
        ),
      ),
      builder: (context, child) {
        final elapsed = controller.duration! * controller.value;
        final pose = piecePoseAt(running.reaction, elapsed);
        return Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.none,
          children: [
            Transform.translate(
              offset: Offset(pose.shift * size.width, 0),
              child: Transform.scale(
                scale: pose.scale,
                alignment: Alignment.topLeft,
                origin: bounds.center,
                child: child,
              ),
            ),
            if (running.reaction == TapReaction.correct)
              for (var index = 0; index < starCount; index++) _star(index, elapsed, bounds),
          ],
        );
      },
    );
  }

  Widget _star(int index, Duration elapsed, Rect bounds) {
    final pose = starPoseAt(index, elapsed, pieceBounds: bounds, pictureWidth: size.width);
    final side = starSize(size.width);
    return Positioned(
      left: pose.center.dx - side / 2,
      top: pose.center.dy - side / 2,
      width: side,
      height: side,
      // The fading is in the colour: seven Opacity layers would each cost a
      // save-layer every frame.
      child: Transform.scale(
        scale: pose.scale,
        child: Icon(Icons.star_rounded, size: side, color: _gold.withValues(alpha: pose.opacity)),
      ),
    );
  }
}

class _PieceClipper extends CustomClipper<Path> {
  const _PieceClipper(this.path);

  final Path path;

  @override
  Path getClip(Size size) => path;

  @override
  bool shouldReclip(_PieceClipper oldClipper) => oldClipper.path != path;
}
