import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:todo_tasks/features/sync/domain/cloud_config.dart';
import 'package:todo_tasks/features/settings/data/settings_store.dart';
import 'package:todo_tasks/features/settings/domain/app_settings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dir;
  late SettingsStore store;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('todo_settings');
    store = SettingsStore(dataDir: dir.path);
  });

  tearDown(() async {
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  group('defaults', () {
    test('a fresh install follows the system and ships the worker', () {
      final settings = AppSettings(store: store);
      expect(settings.locale, isNull);
      expect(settings.themeMode, ThemeMode.system);
      expect(settings.autoArchiveEnabled, isTrue);
      expect(settings.autoArchiveDays, 30);
      expect(settings.workerUrl, CloudConfig.defaultWorkerUrl);
      expect(settings.hasWorkerUrl, isTrue);
    });

    test('the language is resolved from the system when none is chosen', () {
      final settings = AppSettings(store: store);
      expect(settings.resolveLocale(const Locale('ar', 'EG')), AppSettings.arabic);
      expect(settings.resolveLocale(const Locale('fr')), AppSettings.english);
    });

    test('a chosen language wins over the system one', () {
      final settings = AppSettings(store: store, locale: AppSettings.arabic);
      expect(settings.resolveLocale(const Locale('en')), AppSettings.arabic);
      expect(settings.isArabic, isTrue);
    });
  });

  group('loading', () {
    test('what was saved comes back', () async {
      await store.save(<String, Object?>{
        'locale': 'ar',
        'theme': 'dark',
        'autoArchiveEnabled': false,
        'autoArchiveDays': 7,
        'workerUrl': 'https://example.com',
      });

      final settings = await AppSettings.load(store);
      expect(settings.locale, AppSettings.arabic);
      expect(settings.themeMode, ThemeMode.dark);
      expect(settings.autoArchiveEnabled, isFalse);
      expect(settings.autoArchiveDays, 7);
      expect(settings.workerUrl, 'https://example.com');
    });

    test('unknown values fall back instead of failing', () async {
      await store.save(<String, Object?>{
        'locale': 'system',
        'theme': 'sepia',
        'autoArchiveEnabled': 'yes',
        'autoArchiveDays': 'thirty',
        'workerUrl': '   ',
      });

      final settings = await AppSettings.load(store);
      expect(settings.locale, isNull);
      expect(settings.themeMode, ThemeMode.system);
      expect(settings.autoArchiveEnabled, isTrue);
      expect(settings.autoArchiveDays, 30);
      expect(settings.workerUrl, CloudConfig.defaultWorkerUrl);
    });

    test('the archive window is clamped to a sane range', () async {
      await store.save(<String, Object?>{'autoArchiveDays': 0});
      expect((await AppSettings.load(store)).autoArchiveDays, 1);

      await store.save(<String, Object?>{'autoArchiveDays': 900});
      expect((await AppSettings.load(store)).autoArchiveDays, 365);
    });

    test('a placeholder worker address reads as the shipped one', () async {
      await store.save(<String, Object?>{
        'workerUrl': 'https://${CloudConfig.placeholder}.workers.dev',
      });
      final settings = await AppSettings.load(store);
      expect(settings.workerUrl, CloudConfig.defaultWorkerUrl);
      expect(settings.hasWorkerUrl, isTrue);
    });
  });

  group('changing a setting', () {
    test('the language is saved and listeners hear about it', () async {
      final settings = AppSettings(store: store);
      var notified = 0;
      settings.addListener(() => notified++);

      await settings.setLocale(AppSettings.arabic);
      expect(settings.locale, AppSettings.arabic);
      expect(notified, 1);
      expect((await store.load())['locale'], 'ar');

      await settings.setLocale(AppSettings.arabic);
      expect(notified, 1, reason: 'the same language is not a change');

      await settings.setLocale(null);
      expect((await store.load())['locale'], 'system');
    });

    test('the theme is saved, and the brightness toggle flips it', () async {
      final settings = AppSettings(store: store);
      await settings.setThemeMode(ThemeMode.dark);
      expect((await store.load())['theme'], 'dark');

      await settings.toggleBrightness(Brightness.dark);
      expect(settings.themeMode, ThemeMode.light);

      await settings.toggleBrightness(Brightness.light);
      expect(settings.themeMode, ThemeMode.dark);
    });

    test('the archive rule is saved and clamped', () async {
      final settings = AppSettings(store: store);
      await settings.setAutoArchive(enabled: false, days: 0);
      expect(settings.autoArchiveEnabled, isFalse);
      expect(settings.autoArchiveDays, 1);
      final saved = await store.load();
      expect(saved['autoArchiveEnabled'], isFalse);
      expect(saved['autoArchiveDays'], 1);

      await settings.setAutoArchive(enabled: true, days: 500);
      expect(settings.autoArchiveDays, 365);
    });

    test('a typed worker address is normalized before it is stored', () async {
      final settings = AppSettings(store: store);
      await settings.setWorkerUrl('example.com');
      expect(settings.workerUrl, 'https://example.com');
      expect((await store.load())['workerUrl'], 'https://example.com');

      await settings.setWorkerUrl('');
      expect(settings.workerUrl, CloudConfig.defaultWorkerUrl);
      expect(settings.hasWorkerUrl, isTrue);
    });

    test('an address that cannot be one is kept as typed and refused', () async {
      final settings = AppSettings(store: store);
      await settings.setWorkerUrl('ftp://example.com');
      expect(settings.hasWorkerUrl, isFalse);
      expect((await store.load())['workerUrl'], 'ftp://example.com');
    });
  });
}
