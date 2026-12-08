import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// The parent's switch for the «Скажи сам» trial (see `SayItMode`): off by
/// default. Kept on the device only, in a small file in the app's private
/// folder, so it survives closing the app between test sessions.
class SayItSetting extends ValueNotifier<bool> {
  SayItSetting({Future<Directory> Function()? directory})
      : _directory = directory ?? getApplicationSupportDirectory,
        super(false);

  static final SayItSetting instance = SayItSetting();

  final Future<Directory> Function() _directory;

  Future<File> _file() async => File('${(await _directory()).path}/say_it.json');

  /// Reads the saved value; any trouble leaves it off.
  Future<void> load() async {
    try {
      final file = await _file();
      if (!await file.exists()) return;
      final json = jsonDecode(await file.readAsString());
      value = json is Map && json['on'] == true;
    } catch (_) {
      value = false;
    }
  }

  Future<void> set(bool on) async {
    value = on;
    try {
      final file = await _file();
      await file.parent.create(recursive: true);
      await file.writeAsString(jsonEncode({'on': on}));
    } catch (_) {
      // Not saved: it is still on for this run of the app.
    }
  }
}
