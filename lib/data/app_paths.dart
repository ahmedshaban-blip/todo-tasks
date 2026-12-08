import 'dart:io';

import 'package:path/path.dart' as p;

/// Where the app keeps its data. Resolved from the environment rather than a
/// plugin so the app has one fewer native dependency, and so tests can point it
/// at a temporary folder.
class AppPaths {
  const AppPaths({required this.dataDir});

  final String dataDir;

  static const String folderName = 'TodoTasks';

  static AppPaths resolve({
    Map<String, String>? environment,
    String? overrideDataDir,
  }) {
    if (overrideDataDir != null && overrideDataDir.isNotEmpty) {
      return AppPaths(dataDir: overrideDataDir);
    }
    final env = environment ?? Platform.environment;
    if (Platform.isWindows) {
      final base =
          env['LOCALAPPDATA'] ?? env['APPDATA'] ?? Directory.current.path;
      return AppPaths(dataDir: p.join(base, folderName));
    }
    if (Platform.isMacOS) {
      final home = env['HOME'] ?? Directory.current.path;
      return AppPaths(
        dataDir: p.join(home, 'Library', 'Application Support', folderName),
      );
    }
    final xdg = env['XDG_DATA_HOME'];
    final home = env['HOME'] ?? Directory.current.path;
    final base =
        (xdg != null && xdg.isNotEmpty) ? xdg : p.join(home, '.local', 'share');
    return AppPaths(dataDir: p.join(base, 'todo_tasks'));
  }
}
