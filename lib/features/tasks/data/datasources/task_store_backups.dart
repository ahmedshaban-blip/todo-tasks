part of 'task_store.dart';

/// The backup and transfer half of the store: the file on disk is the same
/// one the store owns, so these stay in the same library.
extension TaskStoreBackups on TaskStore {
  /// A dated copy of the current data, kept in `backups/`.
  Future<BackupInfo?> backupNow(List<Task> tasks) async {
    if (tasks.isEmpty) return null;
    await backupDir.create(recursive: true);
    final now = clock.now();
    final target = File(p.join(backupDir.path, _backupName(now)));
    await target.writeAsString(
      TaskCodec.encode(tasks, savedAt: now),
      flush: true,
    );
    await pruneBackups();
    return BackupInfo(
      path: target.path,
      createdAt: now,
      taskCount: tasks.length,
      sizeBytes: await target.length(),
    );
  }

  /// One backup per calendar day, written the first time the app runs that day.
  Future<BackupInfo?> ensureDailyBackup(List<Task> tasks) async {
    if (tasks.isEmpty) return null;
    final now = clock.now();
    final name = _backupName(now);
    final target = File(p.join(backupDir.path, name));
    if (await target.exists()) return null;
    return backupNow(tasks);
  }

  Future<void> pruneBackups() async {
    if (!await backupDir.exists()) return;
    final files = await _backupFiles();
    if (files.length <= keepBackups) return;
    final sorted = files.toList()..sort((a, b) => b.path.compareTo(a.path));
    for (final file in sorted.skip(keepBackups)) {
      try {
        await file.delete();
      } on FileSystemException {
        // Nothing useful to do; the next prune will try again.
      }
    }
  }

  Future<List<BackupInfo>> listBackups() async {
    final files = await _backupFiles();
    final infos = <BackupInfo>[];
    for (final file in files) {
      try {
        final text = await file.readAsString();
        final tasks = TaskCodec.decode(text);
        infos.add(
          BackupInfo(
            path: file.path,
            createdAt: TaskCodec.savedAt(text) ?? (await file.lastModified()),
            taskCount: tasks.length,
            sizeBytes: await file.length(),
          ),
        );
      } on FormatException {
        continue;
      } on FileSystemException {
        continue;
      }
    }
    infos.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return infos;
  }

  Future<List<Task>> readBackup(String path) async {
    final file = File(path);
    if (!await file.exists()) {
      throw const FileSystemException('That backup file is gone.');
    }
    return TaskCodec.decode(await file.readAsString());
  }

  Future<File> exportTo(String path, List<Task> tasks) async {
    final file = File(path);
    await file.parent.create(recursive: true);
    await file.writeAsString(
      TaskCodec.encode(tasks, savedAt: clock.now()),
      flush: true,
    );
    return file;
  }

  /// Fallback export location when the user has not picked a file.
  Future<File> exportToDefaultLocation(List<Task> tasks) async {
    await exportsDir.create(recursive: true);
    final stamp = TaskStore._stamp(clock.now());
    return exportTo(p.join(exportsDir.path, 'todo-tasks-$stamp.json'), tasks);
  }

  Future<List<Task>> importFrom(String path) async {
    final file = File(path);
    if (!await file.exists()) {
      throw const FileSystemException('That file does not exist.');
    }
    return TaskCodec.decode(await file.readAsString());
  }
}
