import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/app.dart';
import 'package:todo_tasks/features/sync/data/account_cache.dart';
import 'package:todo_tasks/features/sync/data/api.dart';
import 'package:todo_tasks/features/sync/domain/cloud_config.dart';
import 'package:todo_tasks/features/sync/domain/cloud_services.dart';
import 'package:todo_tasks/features/sync/domain/cloud_session.dart';
import 'package:todo_tasks/features/sync/presentation/sync_controller.dart';
import 'package:todo_tasks/features/sync/data/sync_state.dart';
import 'package:todo_tasks/features/sync/data/token_store.dart';
import 'package:todo_tasks/core/services/clock.dart';
import 'package:todo_tasks/core/storage/app_paths.dart';
import 'package:todo_tasks/features/settings/data/settings_store.dart';
import 'package:todo_tasks/features/tasks/data/task_repository.dart';
import 'package:todo_tasks/features/tasks/data/task_store.dart';
import 'package:todo_tasks/features/settings/domain/app_settings.dart';
import 'package:todo_tasks/core/services/file_dialogs.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Android and iOS get their folder from the platform (path_provider), so
  // this is a call, not a constant: on Windows, macOS and Linux it still
  // resolves from the environment exactly as before.
  final paths = await AppPaths.resolve();
  const clock = Clock();
  final store = TaskStore(dataDir: Directory(paths.dataDir), clock: clock);
  final settings = await AppSettings.load(
    SettingsStore(dataDir: paths.dataDir),
  );

  final syncState = SyncStateStore(dataDir: paths.dataDir);
  final cache = AccountCache(store: store, state: syncState);
  final api = HttpCloudApi(
    baseUrl: () => CloudConfig.tryParse(settings.workerUrl) ?? Uri(),
    clock: clock,
  );
  final session = CloudSession(
    api: api,
    tokens: SecureTokenStore(),
    clock: clock,
  );

  // A secret store that cannot be read is not the same as nobody being signed
  // in: reading it as a sign-out would hand the local copy to the "wrong
  // account" rule and delete it. Keep the rows and say so on the account
  // screen instead.
  final storageReadable = await session.restore();

  final repository = TaskRepository(store: store, clock: clock);
  await repository.load(
    source: storageReadable
        ? await cache.loadFor(session.user?.id)
        : await store.load(),
  );
  await repository.runAutoArchive(
    enabled: settings.autoArchiveEnabled,
    days: settings.autoArchiveDays,
  );

  final sync = SyncController(
    api: api,
    session: session,
    repository: repository,
    stateStore: syncState,
    cache: cache,
    clock: clock,
  );

  runApp(
    TodoTasksApp(
      repository: repository,
      settings: settings,
      files: const NativeFileDialogs(),
      clock: clock,
      cloud: CloudServices(session: session, sync: sync),
    ),
  );

  // From here on the cloud looks after itself: a sync every few minutes while
  // signed in, one shortly after a local change, and one now if this launch
  // came back to a signed-in account.
  sync.start();
  if (session.isSignedIn) unawaited(sync.syncNow());
}
