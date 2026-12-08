import 'package:flutter_test/flutter_test.dart';
import 'package:yandee/domain/models/scene.dart';

void main() {
  final json = {
    'id': 'city',
    'version': 3,
    'title': 'Город',
    'minAgeMonths': 12,
    'background': 'background.png',
    'objects': [
      {
        'id': 'tree_1',
        'label': 'Дерево',
        'audio': 'tree_1.mp3',
        'rect': {'x': 0.12, 'y': 0.45, 'width': 0.10, 'height': 0.20},
      },
    ],
  };

  test('Scene.fromJson parses top-level fields', () {
    final scene = Scene.fromJson(json);
    expect(scene.id, 'city');
    expect(scene.version, 3);
    expect(scene.title, 'Город');
    expect(scene.minAgeMonths, 12);
    expect(scene.background, 'background.png');
    expect(scene.objects, hasLength(1));
  });

  test('SceneObject.fromJson parses id/label/audio/rect', () {
    final object = Scene.fromJson(json).objects.first;
    expect(object.id, 'tree_1');
    expect(object.label, 'Дерево');
    expect(object.audio, 'tree_1.mp3');
    expect(object.rect.x, 0.12);
    expect(object.rect.y, 0.45);
    expect(object.rect.width, 0.10);
    expect(object.rect.height, 0.20);
  });

  test('SceneObject.fromJson reads an optional sound of its own', () {
    expect(Scene.fromJson(json).objects.first.sound, isNull);
    final withSound = {
      ...json,
      'objects': [
        {...(json['objects'] as List<dynamic>).first as Map<String, dynamic>, 'sound': 'tree_1_sound.wav'},
      ],
    };
    expect(Scene.fromJson(withSound).objects.first.sound, 'tree_1_sound.wav');
  });

  test('SceneObject equality compares by id', () {
    final a = Scene.fromJson(json).objects.first;
    final b = Scene.fromJson(json).objects.first;
    expect(a, equals(b));
    expect(a.hashCode, b.hashCode);
  });

  test('a scene cached with a realistic picture (before 1.4.1) still parses', () {
    final scene = Scene.fromJson({
      ...json,
      'realistic': {
        'background': 'background_real.png',
        'rects': {
          'tree_1': {'x': 0.3, 'y': 0.4, 'width': 0.15, 'height': 0.25},
        },
      },
    });
    expect(scene.objects.single.rect.x, 0.12);
  });

  group('outline', () {
    final jsonWithOutlines = {
      ...json,
      'objects': [
        {
          'id': 'fox',
          'label': 'Лиса',
          'audio': 'fox.wav',
          'rect': {'x': 0.1, 'y': 0.1, 'width': 0.2, 'height': 0.2},
          'outline': [
            [0.1, 0.1],
            [0.3, 0.1],
            [0.2, 0.3],
          ],
        },
        {
          'id': 'hare',
          'label': 'Заяц',
          'audio': 'hare.wav',
          'rect': {'x': 0.5, 'y': 0.1, 'width': 0.2, 'height': 0.2},
          'outline': [
            [0.5, 0.1],
            [0.7, 0.1],
            [0.6, 0.3],
          ],
        },
        {
          'id': 'bear',
          'label': 'Медведь',
          'audio': 'bear.wav',
          'rect': {'x': 0.1, 'y': 0.5, 'width': 0.2, 'height': 0.2},
          'outline': [
            [0.1, 0.5],
            [0.3, 0.5],
            [0.2, 0.7],
          ],
        },
        {
          'id': 'tree',
          'label': 'Дерево',
          'audio': 'tree.wav',
          'rect': {'x': 0.5, 'y': 0.5, 'width': 0.2, 'height': 0.2},
        },
      ],
    };

    test('an object without an outline has none', () {
      expect(Scene.fromJson(json).objects.single.outline, isNull);
    });

    test('SceneObject.fromJson parses the outline points in order', () {
      final fox = Scene.fromJson(jsonWithOutlines).objects.first;
      expect(fox.outline!.points, [(x: 0.1, y: 0.1), (x: 0.3, y: 0.1), (x: 0.2, y: 0.3)]);
    });

    test('outlines with the same points are equal', () {
      // Every piece of a path carries the whole path's outline; the game
      // uses this to draw it once.
      final objects = Scene.fromJson(jsonWithOutlines).objects;
      final again = Scene.fromJson(jsonWithOutlines).objects;
      expect(objects.first.outline, again.first.outline);
      expect(objects.first.outline.hashCode, again.first.outline.hashCode);
      expect(objects.first.outline, isNot(objects[1].outline));
    });
  });
}
