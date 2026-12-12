import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:todo_tasks/core/storage/app_paths.dart';

/// One separator, so a test that simulates another platform reads the same on
/// a Windows runner as on a Linux one.
String slashes(String path) => path.replaceAll(r'\\', '/');

void main() {
  group('the folder each desktop platform uses', () {
    test('Windows keeps the tasks under LOCALAPPDATA', () async {
      final paths = await AppPaths.resolve(
        platform: AppPlatform.windows,
        environment: <String, String>{
          'LOCALAPPDATA': r'C:\Users\ahmed\AppData\Local',
        },
      );
      expect(
        paths.dataDir,
        p.join(r'C:\Users\ahmed\AppData\Local', AppPaths.folderName),
      );
    });

    test('Windows falls back to APPDATA, then to the working folder', () async {
      final roaming = await AppPaths.resolve(
        platform: AppPlatform.windows,
        environment: <String, String>{
          'APPDATA': r'C:\Users\ahmed\AppData\Roaming',
        },
      );
      expect(
        roaming.dataDir,
        p.join(r'C:\Users\ahmed\AppData\Roaming', AppPaths.folderName),
      );

      final bare = await AppPaths.resolve(
        platform: AppPlatform.windows,
        environment: <String, String>{},
      );
      expect(bare.dataDir, p.join(Directory.current.path, AppPaths.folderName));
    });

    test('macOS keeps the tasks in Application Support', () async {
      final paths = await AppPaths.resolve(
        platform: AppPlatform.macOS,
        environment: <String, String>{'HOME': '/Users/ahmed'},
      );
      expect(
        slashes(paths.dataDir),
        '/Users/ahmed/Library/Application Support/${AppPaths.folderName}',
      );
    });

    test('Linux follows XDG, then the home folder', () async {
      final xdg = await AppPaths.resolve(
        platform: AppPlatform.linux,
        environment: <String, String>{
          'XDG_DATA_HOME': '/data/xdg',
          'HOME': '/home/ahmed',
        },
      );
      expect(xdg.dataDir, p.join('/data/xdg', 'todo_tasks'));

      final home = await AppPaths.resolve(
        platform: AppPlatform.linux,
        environment: <String, String>{'HOME': '/home/ahmed'},
      );
      expect(
        home.dataDir,
        p.join('/home/ahmed', '.local', 'share', 'todo_tasks'),
      );
    });
  });

  group('phones', () {
    test('iOS uses the folder the platform names', () async {
      final paths = await AppPaths.resolve(
        platform: AppPlatform.ios,
        supportDirectory: () async => '/var/mobile/Containers/Data/App/Support',
      );
      expect(
        paths.dataDir,
        p.join('/var/mobile/Containers/Data/App/Support', AppPaths.folderName),
      );
    });

    test('a platform that names no folder is an error, not a guess', () async {
      await expectLater(
        AppPaths.resolve(
          platform: AppPlatform.ios,
          supportDirectory: () async => null,
        ),
        throwsA(isA<AppPathsException>()),
      );
      await expectLater(
        AppPaths.resolve(
          platform: AppPlatform.android,
          supportDirectory: () async => '',
        ),
        throwsA(isA<AppPathsException>()),
      );
    });

    test('the error says why the app cannot start', () {
      const error = AppPathsException('nowhere to keep the tasks');
      expect(error.toString(), contains('nowhere to keep the tasks'));
      expect(error.message, 'nowhere to keep the tasks');
    });
  });

  group('overrides', () {
    test('a given folder wins over the platform', () async {
      final paths = await AppPaths.resolve(
        platform: AppPlatform.windows,
        overrideDataDir: '/tmp/pinned',
        environment: <String, String>{'LOCALAPPDATA': r'C:\elsewhere'},
      );
      expect(paths.dataDir, '/tmp/pinned');
    });

    test('an empty override is ignored', () async {
      final paths = await AppPaths.resolve(
        platform: AppPlatform.linux,
        overrideDataDir: '',
        environment: <String, String>{'HOME': '/home/ahmed'},
      );
      expect(
        paths.dataDir,
        p.join('/home/ahmed', '.local', 'share', 'todo_tasks'),
      );
    });

    test('the running platform is one of the five the app knows', () {
      expect(AppPlatform.values, contains(AppPaths.currentPlatform));
    });
  });
}
