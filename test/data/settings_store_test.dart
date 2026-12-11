import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:todo_tasks/features/settings/data/settings_store.dart';

void main() {
  late Directory dir;
  late SettingsStore store;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('todo_settings_store');
    store = SettingsStore(dataDir: dir.path);
  });

  tearDown(() async {
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  test('a missing file reads as no settings', () async {
    expect(await store.load(), isEmpty);
  });

  test('what is saved comes back', () async {
    await store.save(<String, Object?>{'theme': 'dark', 'autoArchiveDays': 5});
    final loaded = await store.load();
    expect(loaded['theme'], 'dark');
    expect(loaded['autoArchiveDays'], 5);
    expect(store.file.path, endsWith('settings.json'));
  });

  test('a second save keeps the previous file as a backup', () async {
    await store.save(<String, Object?>{'theme': 'dark'});
    await store.save(<String, Object?>{'theme': 'light'});
    final backup = File('${store.file.path}.bak');
    expect(await backup.exists(), isTrue);
    expect(jsonDecode(await backup.readAsString())['theme'], 'dark');
  });

  test('an unreadable file reads as no settings instead of throwing', () async {
    await store.file.writeAsString('{ this is not json');
    expect(await store.load(), isEmpty);
  });

  test('a file that is not an object reads as no settings', () async {
    await store.file.writeAsString('[1, 2, 3]');
    expect(await store.load(), isEmpty);
  });

  test('an empty file reads as no settings', () async {
    await store.file.writeAsString('   ');
    expect(await store.load(), isEmpty);
  });
}
