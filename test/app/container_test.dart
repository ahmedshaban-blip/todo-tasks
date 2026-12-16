import 'dart:io';

import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'package:todo_tasks/app/di/dependency_injection.dart';
import 'package:todo_tasks/core/storage/app_paths.dart';
import 'package:todo_tasks/features/settings/domain/app_settings.dart';
import 'package:todo_tasks/features/sync/data/account_cache.dart';
import 'package:todo_tasks/features/sync/domain/cloud_session.dart';
import 'package:todo_tasks/features/sync/presentation/sync_controller.dart';
import 'package:todo_tasks/features/tasks/data/repositories/task_repository.dart';
import 'package:todo_tasks/features/tasks/data/datasources/task_store.dart';
import 'package:todo_tasks/features/tasks/domain/repositories/task_snapshot_store.dart';
import 'package:todo_tasks/features/tasks/domain/repositories/tasks_repository.dart';
import 'package:todo_tasks/features/tasks/presentation/cubit/tasks_cubit.dart';

/// Builds the real container and resolves the real types.
///
/// This is the guard for a defect that shipped three times: GetIt matches the
/// exact type it is asked for, so a factory that asks for an interface throws
/// at boot when only the class was registered, and the app dies before its
/// first frame. Constructing the container here makes that a failing test
/// instead of a screenshot from his phone.
class FakeSecureStorage extends FlutterSecureStoragePlatform
    with MockPlatformInterfaceMixin {
  final Map<String, String> values = <String, String>{};

  @override
  Future<void> write({
    required String key,
    required String value,
    required Map<String, String> options,
  }) async => values[key] = value;

  @override
  Future<String?> read({
    required String key,
    required Map<String, String> options,
  }) async => values[key];

  @override
  Future<bool> containsKey({
    required String key,
    required Map<String, String> options,
  }) async => values.containsKey(key);

  @override
  Future<void> delete({
    required String key,
    required Map<String, String> options,
  }) async => values.remove(key);

  @override
  Future<void> deleteAll({required Map<String, String> options}) async =>
      values.clear();

  @override
  Future<Map<String, String>> readAll({
    required Map<String, String> options,
  }) async => Map<String, String>.of(values);
}

void main() {
  late Directory dir;
  late FlutterSecureStoragePlatform originalStorage;
  SyncController? created;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('todo_container');
    originalStorage = FlutterSecureStoragePlatform.instance;
    FlutterSecureStoragePlatform.instance = FakeSecureStorage();
  });

  tearDown(() async {
    // The controller listens to the session and the repository. Dropping the
    // container is not enough to stop it, so it is closed here rather than
    // left running inside the isolate for whatever test comes next.
    created?.dispose();
    created = null;
    FlutterSecureStoragePlatform.instance = originalStorage;
    await getIt.reset();
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  test('the container boots and resolves every type the app resolves', () async {
    final bootstrap = await configureDependencies(
      paths: AppPaths(dataDir: dir.path),
    );

    created = bootstrap.sync;
    expect(bootstrap.dependencies.repository, isA<TaskRepository>());
    expect(bootstrap.sync, isA<SyncController>());
    expect(bootstrap.session, isA<CloudSession>());
    expect(bootstrap.dependencies.settings, isA<AppSettings>());

    // The types the screens and the sync loop ask for after boot. Each one
    // that was missing a registration used to throw here, on the phone, as
    // "Object/factory with type X is not registered inside GetIt".
    expect(getIt<TaskSnapshotStore>(), isA<TaskStore>());
    expect(getIt<TasksRepository>(), isA<TaskRepository>());
    expect(getIt<AccountCache>(), isA<AccountCache>());
    expect(getIt<SyncController>(), isA<SyncController>());
    expect(getIt<CloudSession>(), isA<CloudSession>());
    expect(getIt<TasksCubit>(), isA<TasksCubit>());
  });

  test('a second boot starts from nothing instead of colliding', () async {
    await configureDependencies(paths: AppPaths(dataDir: dir.path));
    // Try again on the failure screen runs the same function again; GetIt
    // refuses a duplicate registration, so this is the retry path.
    final again = await configureDependencies(
      paths: AppPaths(dataDir: dir.path),
    );
    created = again.sync;
    expect(again.dependencies.repository, isA<TaskRepository>());
  });
}
