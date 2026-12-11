part of 'task_repository.dart';

/// Moving tasks in and out: export, import, backups and sync.

Future<int> _actImportTasks(TaskRepository a, List<Task> incoming, bool replace) async {
    if (replace) {
      final next = incoming.toList();
      await a._commit(next);
      a._reindexSortOrder();
      return next.length;
    }
    final existing = <String>{for (final task in a._tasks) task.id};
    final additions = <Task>[
      for (final task in incoming)
        if (!existing.contains(task.id)) task,
    ];
    if (additions.isEmpty) return 0;
    await a._commit(<Task>[...a._tasks, ...additions]);
    return additions.length;
  }

Future<int> _actImportJson(TaskRepository a, String source, bool replace) async {
    final tasks = TaskCodec.decode(source);
    return a.importTasks(tasks, replace: replace);
  }

Future<void> _actBackupNow(TaskRepository a) async {
    await a._store.backupNow(a._tasks);
  }

Future<void> _actRestoreBackup(TaskRepository a, String path) async {
    final tasks = await a._store.readBackup(path);
    await a._commit(tasks);
    a._reindexSortOrder();
  }

Future<void> _actClearLocalCopy(TaskRepository a) async {
    a._tasks = <Task>[];
    a.clearHistory();
    await a._store.clearAll();
    a._notify();
  }

Future<void> _actReplaceFromSync(TaskRepository a, List<Task> tasks) async {
    if (TaskRepository._sameTasks(a._tasks, tasks)) return;
    a._tasks = tasks;
    a._reindexSortOrder();
    a._notify();
    await a._persist();
  }
