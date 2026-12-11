import 'dart:io';

import 'package:path/path.dart' as p;

import 'package:todo_tasks/core/atomic_file.dart';
import 'package:todo_tasks/core/clock.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/data/task_codec.dart';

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
class TaskStore {
  TaskStore({
    required this.dataDir,
    required this.clock,
    this.keepBackups = 14,
  });

  final Directory dataDir;
  final Clock clock;
  final int keepBackups;

  File get file => File(p.join(dataDir.path, 'tasks.json'));

  File get backupOfPrevious => AtomicFile(file).backupFile;

  Directory get backupDir => Directory(p.join(dataDir.path, 'backups'));

  Directory get exportsDir => Directory(p.join(dataDir.path, 'exports'));

  Future<StoreLoadResult> load() async {
    for (final candidate in <File>[file, backupOfPrevious]) {
      final loaded = await _tryRead(candidate);
      if (loaded != null) return loaded;
    }
    for (final backup in await listBackups()) {
      final loaded = await _tryRead(File(backup.path));
      if (loaded != null) {
        return StoreLoadResult(
          tasks: loaded.tasks,
          recoveredFrom: backup.path,
        );
      }
    }
    return const StoreLoadResult(tasks: <Task>[]);
  }

  Future<StoreLoadResult?> _tryRead(File candidate) async {
    if (!await candidate.exists()) return null;
    try {
      final text = await candidate.readAsString();
      final tasks = TaskCodec.decode(text);
      return StoreLoadResult(tasks: tasks);
    } on FormatException {
      return null;
    } on FileSystemException {
      return null;
    }
  }

  Future<void> save(List<Task> tasks) async {
    await dataDir.create(recursive: true);
    await AtomicFile(file).write(TaskCodec.encode(tasks, savedAt: clock.now()));
  }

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

  /// Removes the whole local copy: the task file, the previous version kept
  /// beside it, and the dated backups. Signing out promises exactly this, so
  /// it must delete the files rather than write an empty list over them.
  Future<void> clearAll() async {
    for (final target in <File>[file, backupOfPrevious]) {
      try {
        if (await target.exists()) await target.delete();
      } on FileSystemException {
        // A missing file is the state we want; nothing to do.
      }
    }
    try {
      if (await backupDir.exists()) await backupDir.delete(recursive: true);
    } on FileSystemException {
      // Same: a leftover backup must not stop a sign-out.
    }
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
        infos.add(BackupInfo(
          path: file.path,
          createdAt: TaskCodec.savedAt(text) ?? (await file.lastModified()),
          taskCount: tasks.length,
          sizeBytes: await file.length(),
        ));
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
    final stamp = _stamp(clock.now());
    return exportTo(p.join(exportsDir.path, 'todo-tasks-$stamp.json'), tasks);
  }

  Future<List<Task>> importFrom(String path) async {
    final file = File(path);
    if (!await file.exists()) {
      throw const FileSystemException('That file does not exist.');
    }
    return TaskCodec.decode(await file.readAsString());
  }

  Future<List<File>> _backupFiles() async {
    if (!await backupDir.exists()) return const <File>[];
    final entries = await backupDir.list().toList();
    return <File>[
      for (final entry in entries)
        if (entry is File && entry.path.endsWith('.json')) entry,
    ];
  }

  String _backupName(DateTime now) => 'tasks-${_stamp(now)}.json';

  static String _stamp(DateTime value) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${value.year}-${two(value.month)}-${two(value.day)}'
        '-${two(value.hour)}${two(value.minute)}${two(value.second)}';
  }
}
