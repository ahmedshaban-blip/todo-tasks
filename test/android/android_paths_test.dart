import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:todo_tasks/core/services/clock.dart';
import 'package:todo_tasks/core/storage/app_paths.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/data/datasources/task_store.dart';

/// The platform's answer to "where may this app write?". On Android that is
/// the only answer there is: no HOME, no XDG, no writable working directory.
class FakePathProvider extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  FakePathProvider({this.support, this.failure});

  final String? support;
  final Object? failure;

  int supportCalls = 0;

  @override
  Future<String?> getApplicationSupportPath() async {
    supportCalls++;
    if (failure != null) throw failure!;
    return support;
  }
}

/// One separator, so a test that simulates another platform reads the same on
/// a Windows runner as on a Linux one.
String slashes(String path) => path.replaceAll(r'\\', '/');

void main() {
  late PathProviderPlatform originalProvider;

  setUp(() {
    originalProvider = PathProviderPlatform.instance;
  });

  tearDown(() {
    PathProviderPlatform.instance = originalProvider;
  });

  /// The environment a Linux or Windows machine would have. None of it may be
  /// used on a phone: `/home/...` does not exist there.
  const Map<String, String> desktopEnvironment = <String, String>{
    'HOME': '/home/ahmed',
    'XDG_DATA_HOME': '/home/ahmed/.local/share',
    'LOCALAPPDATA': r'C:\Users\Ahmed\AppData\Local',
    'APPDATA': r'C:\Users\Ahmed\AppData\Roaming',
  };

  group('Android', () {
    test('the data folder is the one the platform gives the app', () async {
      final provider = FakePathProvider(
        support: '/data/user/0/com.ahmedshaban.todotasks/files',
      );
      PathProviderPlatform.instance = provider;

      final paths = await AppPaths.resolve(
        platform: AppPlatform.android,
        environment: desktopEnvironment,
      );

      expect(
        paths.dataDir,
        p.join('/data/user/0/com.ahmedshaban.todotasks/files', 'TodoTasks'),
      );
      // The point of the test: nothing from a desktop environment leaked in.
      expect(paths.dataDir, isNot(contains('/home/ahmed')));
      expect(paths.dataDir, isNot(contains('AppData')));
      expect(provider.supportCalls, 1);
    });

    test('a platform that names no folder is an error, not a guess', () async {
      PathProviderPlatform.instance = FakePathProvider(support: null);

      expect(
        () => AppPaths.resolve(platform: AppPlatform.android),
        throwsA(isA<AppPathsException>()),
      );
      PathProviderPlatform.instance = FakePathProvider(support: '');
      expect(
        () => AppPaths.resolve(platform: AppPlatform.android),
        throwsA(isA<AppPathsException>()),
      );
    });

    test(
      'a platform call that fails is not papered over with a fallback',
      () async {
        PathProviderPlatform.instance = FakePathProvider(
          failure: const FileSystemException('no such directory'),
        );

        await expectLater(
          AppPaths.resolve(platform: AppPlatform.android),
          throwsA(isA<FileSystemException>()),
        );
      },
    );

    test(
      'the tasks written at that path come back on the next start',
      () async {
        final root = await Directory.systemTemp.createTemp('todo_android_home');
        addTearDown(() async {
          if (await root.exists()) await root.delete(recursive: true);
        });
        PathProviderPlatform.instance = FakePathProvider(support: root.path);

        final paths = await AppPaths.resolve(platform: AppPlatform.android);
        expect(paths.dataDir, p.join(root.path, 'TodoTasks'));

        final clock = FixedClock(DateTime(2026, 12, 8, 9));
        final first = TaskStore(
          dataDir: Directory(paths.dataDir),
          clock: clock,
        );
        await first.save(<Task>[
          Task(
            id: 't1',
            title: 'Added on the phone',
            createdAt: DateTime(2026, 12, 1, 8),
            updatedAt: DateTime(2026, 12, 1, 8),
          ),
        ]);

        // A second launch resolves the same folder and reads what the first one
        // wrote, which is what "the app remembers your tasks" means on a phone.
        final again = await AppPaths.resolve(platform: AppPlatform.android);
        final second = TaskStore(
          dataDir: Directory(again.dataDir),
          clock: clock,
        );
        final loaded = await second.load();

        expect(loaded.tasks.single.title, 'Added on the phone');
        expect(
          await Directory(p.join(root.path, 'TodoTasks')).exists(),
          isTrue,
        );
      },
    );
  });

  group('the desktops keep the folders they already had', () {
    test('Windows: LOCALAPPDATA\\TodoTasks', () async {
      final paths = await AppPaths.resolve(
        platform: AppPlatform.windows,
        environment: desktopEnvironment,
      );

      expect(
        paths.dataDir,
        p.join(desktopEnvironment['LOCALAPPDATA']!, 'TodoTasks'),
      );
    });

    test('Windows: APPDATA when LOCALAPPDATA is missing', () async {
      final paths = await AppPaths.resolve(
        platform: AppPlatform.windows,
        environment: const <String, String>{
          'APPDATA': r'C:\Users\Ahmed\AppData\Roaming',
        },
      );

      expect(
        paths.dataDir,
        p.join(r'C:\Users\Ahmed\AppData\Roaming', 'TodoTasks'),
      );
    });

    test('macOS: Application Support', () async {
      final paths = await AppPaths.resolve(
        platform: AppPlatform.macOS,
        environment: desktopEnvironment,
      );

      expect(
        paths.dataDir,
        p.join('/home/ahmed', 'Library', 'Application Support', 'TodoTasks'),
      );
    });

    test('Linux: XDG_DATA_HOME, and ~/.local/share when it is unset', () async {
      final xdg = await AppPaths.resolve(
        platform: AppPlatform.linux,
        environment: desktopEnvironment,
      );
      expect(slashes(xdg.dataDir), '/home/ahmed/.local/share/todo_tasks');

      final home = await AppPaths.resolve(
        platform: AppPlatform.linux,
        environment: const <String, String>{'HOME': '/home/ahmed'},
      );
      expect(slashes(home.dataDir), '/home/ahmed/.local/share/todo_tasks');
    });

    test('no desktop path asks the platform for anything', () async {
      final provider = FakePathProvider(support: '/never/used');
      PathProviderPlatform.instance = provider;

      await AppPaths.resolve(
        platform: AppPlatform.windows,
        environment: desktopEnvironment,
      );
      await AppPaths.resolve(
        platform: AppPlatform.linux,
        environment: desktopEnvironment,
      );

      expect(provider.supportCalls, 0);
    });
  });

  test(
    'an explicit folder wins over the platform, which is what tests use',
    () async {
      final provider = FakePathProvider(support: '/never/used');
      PathProviderPlatform.instance = provider;

      final paths = await AppPaths.resolve(
        overrideDataDir: '/tmp/somewhere',
        platform: AppPlatform.android,
      );

      expect(paths.dataDir, '/tmp/somewhere');
      expect(provider.supportCalls, 0);
    },
  );
}
