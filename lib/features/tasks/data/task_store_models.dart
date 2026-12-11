
import 'package:path/path.dart' as p;

import 'package:todo_tasks/features/tasks/domain/entities/task.dart';


class BackupInfo {
  const BackupInfo({
    required this.path,
    required this.createdAt,
    required this.taskCount,
    required this.sizeBytes,
  });

  final String path;
  final DateTime createdAt;
  final int taskCount;
  final int sizeBytes;

  String get fileName => p.basename(path);
}

class StoreLoadResult {
  const StoreLoadResult({required this.tasks, this.recoveredFrom});

  final List<Task> tasks;

  /// Set when the main file could not be read and the data came from a backup
  /// or the previous version. The app tells the user when this happens.
  final String? recoveredFrom;
}

/// Reads and writes the task file, keeps a `.bak` of the previous version,
/// keeps dated backups, and handles JSON export and import.
