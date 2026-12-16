part of 'task_repository.dart';

/// The one commit path every change goes through: snapshot, notify, write.

Future<void> _actReplace(TaskRepository a, Task task) async {
  final index = a._tasks.indexWhere((entry) => entry.id == task.id);
  if (index == -1) return;
  final next = <Task>[...a._tasks];
  next[index] = task;
  await a._commit(next);
}

/// Queues the write behind any write already running.
///
/// Two saves can be in flight at once: an edit and a sync that lands on top of
/// it, or two edits a moment apart. They share one temporary file, so the one
/// that finishes last used to decide what was on disk, even when it carried the
/// older list. That is how an edit could be right on screen and gone after a
/// restart. The queue makes the writes take turns, and each one writes the rows
/// as they are when its turn comes, so the file always ends up holding the
/// newest state.
Future<void> _actPersist(TaskRepository a) {
  final queued = a._writes.then((_) => _actWriteNow(a));
  // The tail must never be a rejected future: everything queued behind one
  // would skip its write and the app would stop saving without saying so. The
  // caller still hears about the failure through the future this returns.
  a._writes = queued.then((_) {}, onError: (Object _) {});
  return queued;
}

Future<void> _actWriteNow(TaskRepository a) async {
  try {
    await a._store.save(a._tasks);
    if (a.lastError != null) {
      a.lastError = null;
      a._notify();
    }
  } on Object catch (error) {
    try {
      a.lastError = 'Could not save to disk: $error';
      a._notify();
    } on Object {
      // Saying it failed must not become a second failure.
    }
  }
}

void _actReindexSortOrder(TaskRepository a) {
  var highest = 0;
  for (final task in a._tasks) {
    if (task.sortIndex > highest) highest = task.sortIndex;
  }
  a._nextSortIndex = highest + 1;
}

List<String> _actCleanTags(TaskRepository a, List<String> tags) {
  final seen = <String>{};
  final cleaned = <String>[];
  for (final tag in tags) {
    final trimmed = tag.trim().replaceAll('#', '');
    if (trimmed.isEmpty) continue;
    if (seen.add(trimmed.toLowerCase())) cleaned.add(trimmed);
  }
  return cleaned;
}

String _actNewId(TaskRepository a) {
  final stamp = a._clock.now().microsecondsSinceEpoch.toRadixString(36);
  final noise = a._random.nextInt(1 << 32).toRadixString(36).padLeft(7, '0');
  return 't$stamp$noise';
}
