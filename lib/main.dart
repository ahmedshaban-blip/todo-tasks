import 'dart:io';

import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/clock.dart';
import 'data/app_paths.dart';
import 'data/settings_store.dart';
import 'data/task_repository.dart';
import 'data/task_store.dart';
import 'state/app_settings.dart';
import 'ui/file_dialogs.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final paths = AppPaths.resolve();
  const clock = Clock();
  final store = TaskStore(dataDir: Directory(paths.dataDir), clock: clock);
  final settings = await AppSettings.load(
    SettingsStore(dataDir: paths.dataDir),
  );
  final repository = TaskRepository(store: store, clock: clock);
  await repository.load();
  await repository.runAutoArchive(
    enabled: settings.autoArchiveEnabled,
    days: settings.autoArchiveDays,
  );

  runApp(
    TodoTasksApp(
      repository: repository,
      settings: settings,
      files: const NativeFileDialogs(),
      clock: clock,
    ),
  );
}
