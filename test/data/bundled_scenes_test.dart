import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:yandee/domain/models/scene.dart';
import 'package:yandee/domain/modes/who_says_mode.dart';

/// Checks the scenes shipped in `assets/demo_content` against the files
/// that sit next to them — the mistakes that are easy to make by hand when
/// adding a scene or marking up a new picture.
void main() {
  final sceneDirs = Directory('assets/demo_content')
      .listSync()
      .whereType<Directory>()
      .where((dir) => File(p.join(dir.path, 'scene.json')).existsSync())
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));

  Scene readScene(Directory dir) =>
      Scene.fromJson(jsonDecode(File(p.join(dir.path, 'scene.json')).readAsStringSync()) as Map<String, dynamic>);

  test('there are bundled scenes to check', () {
    expect(sceneDirs, isNotEmpty);
  });

  test('finding by sound is offered on the farm and in the zoo', () {
    final offered = {
      for (final dir in sceneDirs)
        if (WhoSaysMode.isAvailableIn(readScene(dir).objects)) p.basename(dir.path),
    };
    // At least these two: other scenes get it too once they have enough
    // sounds (new scenes are being added in parallel), with no code change.
    expect(offered, containsAll(['farm', 'zoo']));
  });

  for (final dir in sceneDirs) {
    final sceneId = p.basename(dir.path);

    test('$sceneId: every file the scene refers to exists', () {
      final scene = readScene(dir);
      expect(scene.id, sceneId);
      expect(File(p.join(dir.path, scene.background)).existsSync(), isTrue, reason: scene.background);
      expect(File(p.join(dir.path, 'thumb.png')).existsSync(), isTrue, reason: 'thumb.png');
      for (final object in scene.objects) {
        expect(File(p.join(dir.path, object.audio)).existsSync(), isTrue, reason: object.audio);
        final sound = object.sound;
        if (sound != null) expect(File(p.join(dir.path, sound)).existsSync(), isTrue, reason: sound);
      }
    });

    test('$sceneId: outlines are polygons inside the picture, for objects that exist', () {
      final scene = readScene(dir);
      final outlines = {
        for (final object in scene.objects)
          if (object.outline != null) object.id: object.outline!,
      };
      for (final entry in outlines.entries) {
        expect(entry.value.points.length, greaterThanOrEqualTo(3), reason: entry.key);
        for (final point in entry.value.points) {
          expect(point.x, inInclusiveRange(0, 1), reason: entry.key);
          expect(point.y, inInclusiveRange(0, 1), reason: entry.key);
        }
      }
    });
  }

  // The realistic pictures the forest and the zoo used to have are gone,
  // and with them the toggle that switched to them: nothing bundled may
  // bring either back by accident.
  test('no scene has a realistic picture', () {
    for (final dir in sceneDirs) {
      final json = jsonDecode(File(p.join(dir.path, 'scene.json')).readAsStringSync()) as Map<String, dynamic>;
      expect(json.containsKey('realistic'), isFalse, reason: p.basename(dir.path));
      expect(File(p.join(dir.path, 'background_real.png')).existsSync(), isFalse, reason: p.basename(dir.path));
    }
  });

  // Every scene has the flashlight game, and everything on the picture is
  // something to find, so every object needs its outline. The versions
  // are the ones that added or last corrected them: bumping a scene's
  // version is what gets it re-seeded on devices that already have it.
  const flashlightVersions = {
    'bathroom': 8,
    'farm': 6,
    'forest': 6,
    'home': 7,
    'kitchen': 6,
    'playground': 3,
    'sea': 3,
    'street': 6,
    'toys': 3,
    'zoo': 4,
  };

  test('every bundled scene has the flashlight game', () {
    expect(sceneDirs.map((dir) => p.basename(dir.path)).toSet(), flashlightVersions.keys.toSet());
  });

  for (final MapEntry(key: sceneId, value: version) in flashlightVersions.entries) {
    test('$sceneId: every object can be found in the flashlight game', () {
      final scene = readScene(sceneDirs.singleWhere((dir) => p.basename(dir.path) == sceneId));
      expect(scene.version, greaterThanOrEqualTo(version));
      expect(scene.objects.where((o) => o.outline == null).map((o) => o.id), isEmpty);
    });
  }
}
