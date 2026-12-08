import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yandee/domain/say_it_setting.dart';

void main() {
  test('off by default; once turned on, a fresh start reads it back on', () async {
    final dir = Directory.systemTemp.createTempSync('say_it');
    final setting = SayItSetting(directory: () async => dir);
    await setting.load();
    expect(setting.value, isFalse);

    await setting.set(true);
    final reloaded = SayItSetting(directory: () async => dir);
    await reloaded.load();
    expect(reloaded.value, isTrue);
  });

  test('a broken file leaves it off', () async {
    final dir = Directory.systemTemp.createTempSync('say_it');
    File('${dir.path}/say_it.json').writeAsStringSync('{oops');
    final setting = SayItSetting(directory: () async => dir);
    await setting.load();
    expect(setting.value, isFalse);
  });
}
