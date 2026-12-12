import 'dart:io';

import 'package:path/path.dart' as p;

import 'package:todo_tasks/core/storage/atomic_file.dart';
import 'package:todo_tasks/core/services/clock.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/data/models/task_codec.dart';

import 'package:todo_tasks/features/tasks/data/models/task_store_models.dart';
import 'package:todo_tasks/features/tasks/domain/repositories/task_snapshot_store.dart';


export 'package:todo_tasks/features/tasks/data/models/task_store_models.dart';

part 'task_store_backups.dart';

class TaskStore implements TaskSnapshotStore {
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

  @override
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

  @override
  Future<void> save(List<Task> tasks) async {
    await dataDir.create(recursive: true);
    await AtomicFile(file).write(TaskCodec.encode(tasks, savedAt: clock.now()));
  }



  /// Removes the whole local copy: the task file, the previous version kept
  /// beside it, and the dated backups. Signing out promises exactly this, so
  /// it must delete the files rather than write an empty list over them.
  @override
  Future<void> deleteEverything() async {
    final files = <File>[
      file,
      AtomicFile(file).backupFile,
      AtomicFile(file).tempFile,
    ];
    for (final target in files) {
      try {
        if (await target.exists()) await target.delete();
      } on FileSystemException {
        // A file that will not delete is not a reason to stop clearing the
        // rest, and the next launch will try again.
      }
    }
    try {
      if (await backupDir.exists()) await backupDir.delete(recursive: true);
    } on FileSystemException {
      // Same as above.
    }
  }

  @override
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
