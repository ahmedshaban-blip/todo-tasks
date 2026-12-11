part of 'task_repository.dart';

/// The one commit path every change goes through: snapshot, notify, write.

Future<void> _act_replace(TaskRepository a, Task task) async {
    final index = a._tasks.indexWhere((entry) => entry.id == task.id);
    if (index == -1) return;
    final next = <Task>[...a._tasks];
    next[index] = task;
    await a._commit(next);
  }

Future<void> _act_persist(TaskRepository a) async {
    try {
      await a._store.save(a._tasks);
      if (a.lastError != null) {
        a.lastError = null;
        a._notify();
      }
    } on Object catch (error) {
      a.lastError = 'Could not save to disk: $error';
      a._notify();
    }
  }

void _act_reindexSortOrder(TaskRepository a) {
    var highest = 0;
    for (final task in a._tasks) {
      if (task.sortIndex > highest) highest = task.sortIndex;
    }
    a._nextSortIndex = highest + 1;
  }

List<String> _act_cleanTags(TaskRepository a, List<String> tags) {
    final seen = <String>{};
    final cleaned = <String>[];
    for (final tag in tags) {
      final trimmed = tag.trim().replaceAll('#', '');
      if (trimmed.isEmpty) continue;
      if (seen.add(trimmed.toLowerCase())) cleaned.add(trimmed);
    }
    return cleaned;
  }

String _act_newId(TaskRepository a) {
    final stamp = a._clock.now().microsecondsSinceEpoch.toRadixString(36);
    final noise = a._random.nextInt(1 << 32).toRadixString(36).padLeft(7, '0');
    return 't$stamp$noise';
  }
