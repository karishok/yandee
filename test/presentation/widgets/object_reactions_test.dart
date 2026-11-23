import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yandee/domain/models/object_outline.dart';
import 'package:yandee/domain/models/object_rect.dart';
import 'package:yandee/domain/models/scene_object.dart';
import 'package:yandee/domain/modes/tap_reaction.dart';
import 'package:yandee/presentation/widgets/object_reaction_geometry.dart';
import 'package:yandee/presentation/widgets/object_reactions.dart';

import '../../../tool/src/placeholder_png.dart';

void main() {
  const ball = SceneObject(
    id: 'ball',
    label: 'Мяч',
    audio: 'ball.wav',
    rect: ObjectRect(x: 0.1, y: 0.1, width: 0.2, height: 0.2),
  );
  const cat = SceneObject(
    id: 'cat',
    label: 'Кот',
    audio: 'cat.wav',
    rect: ObjectRect(x: 0.6, y: 0.1, width: 0.2, height: 0.2),
  );
  // Two pieces of one garden path: they share its outline.
  const pathOutline = ObjectOutline([(x: 0.2, y: 0.6), (x: 0.8, y: 0.6), (x: 0.8, y: 0.9)]);
  const path1 = SceneObject(
    id: 'path_1',
    label: 'Дорожка',
    audio: 'path.wav',
    rect: ObjectRect(x: 0.2, y: 0.6, width: 0.3, height: 0.3),
    outline: pathOutline,
  );
  const path2 = SceneObject(
    id: 'path_2',
    label: 'Дорожка',
    audio: 'path.wav',
    rect: ObjectRect(x: 0.5, y: 0.6, width: 0.3, height: 0.3),
    outline: pathOutline,
  );

  final picture = MemoryImage(
    Uint8List.fromList(buildPlaceholderPng(width: 4, height: 6, backgroundRgb: const [150, 200, 240])),
  );

  late StreamController<ObjectReaction> events;
  late Stream<ObjectReaction> stream;

  setUp(() {
    events = StreamController<ObjectReaction>.broadcast(sync: true);
    stream = events.stream;
    addTearDown(events.close);
  });

  Widget host({Object resetOn = 0}) => MaterialApp(
        home: ObjectReactions(reactions: stream, picture: picture, resetOn: resetOn),
      );

  Finder piece(SceneObject object) => find.byKey(ValueKey('object_reaction_${object.id}'));

  testWidgets('a reaction puts the object\'s piece on screen, and it goes when its time is up', (tester) async {
    await tester.pumpWidget(host());
    expect(piece(ball), findsNothing);

    events.add((object: ball, reaction: TapReaction.jump));
    await tester.pump();
    expect(piece(ball), findsOneWidget);

    await tester.pump(jumpDuration - const Duration(milliseconds: 30));
    expect(piece(ball), findsOneWidget);

    // Settling at all also shows nothing keeps repainting once it is over.
    await tester.pumpAndSettle();
    expect(piece(ball), findsNothing);
  });

  testWidgets('a new reaction on a moving object starts over instead of adding a second piece', (tester) async {
    await tester.pumpWidget(host());
    events.add((object: ball, reaction: TapReaction.jump));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    events.add((object: ball, reaction: TapReaction.wrong));
    await tester.pump();
    expect(piece(ball), findsOneWidget);

    // 300 ms more: the first hop would be over by now, the wobble is not.
    await tester.pump(const Duration(milliseconds: 300));
    expect(piece(ball), findsOneWidget);

    await tester.pumpAndSettle();
    expect(piece(ball), findsNothing);
  });

  testWidgets('different objects move at the same time', (tester) async {
    await tester.pumpWidget(host());
    events.add((object: ball, reaction: TapReaction.jump));
    events.add((object: cat, reaction: TapReaction.jump));
    await tester.pump();
    expect(piece(ball), findsOneWidget);
    expect(piece(cat), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('objects sharing an outline move as one piece', (tester) async {
    await tester.pumpWidget(host());
    events.add((object: path1, reaction: TapReaction.jump));
    await tester.pump();
    events.add((object: path2, reaction: TapReaction.jump));
    await tester.pump();
    expect(piece(path1), findsNothing);
    expect(piece(path2), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('a right answer sends out seven stars; a plain jump none', (tester) async {
    await tester.pumpWidget(host());
    events.add((object: ball, reaction: TapReaction.jump));
    await tester.pump();
    expect(find.byIcon(Icons.star_rounded), findsNothing);

    events.add((object: cat, reaction: TapReaction.correct));
    await tester.pump();
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(starCount));

    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.star_rounded), findsNothing);
  });

  testWidgets('a change of resetOn drops every running reaction', (tester) async {
    await tester.pumpWidget(host());
    events.add((object: ball, reaction: TapReaction.jump));
    events.add((object: cat, reaction: TapReaction.correct));
    await tester.pump();

    await tester.pumpWidget(host(resetOn: 1));
    expect(piece(ball), findsNothing);
    expect(piece(cat), findsNothing);
    await tester.pumpAndSettle();
  });

  testWidgets('leaving the screen mid-hop raises nothing and leaves nothing running', (tester) async {
    await tester.pumpWidget(host());
    events.add((object: cat, reaction: TapReaction.wrong));
    events.add((object: ball, reaction: TapReaction.correct));
    await tester.pump(const Duration(milliseconds: 100));
    expect(piece(ball), findsOneWidget);

    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // Nothing is listening any more.
    events.add((object: ball, reaction: TapReaction.jump));
    await tester.pumpAndSettle();
  });

  testWidgets('never takes a touch away from what is underneath', (tester) async {
    var taps = 0;
    await tester.pumpWidget(MaterialApp(
      home: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => taps++),
          ),
          Positioned.fill(
            child: ObjectReactions(reactions: stream, picture: picture, resetOn: 0),
          ),
        ],
      ),
    ));
    events.add((object: ball, reaction: TapReaction.jump));
    await tester.pump();

    // Right on the hopping piece (the test surface is 800x600).
    await tester.tapAt(const Offset(160, 120));
    expect(taps, 1);
    await tester.pumpAndSettle();
  });
}
