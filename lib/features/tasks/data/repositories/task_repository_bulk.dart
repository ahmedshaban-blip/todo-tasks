part of 'task_repository.dart';

/// Operations over many tasks at once.

Future<int> _actMoveAllOverdueToToday(TaskRepository a) async {
  final now = a.today;
  final late = TaskQueries.forView(TaskView.overdue, a._tasks, now);
  if (late.isEmpty) return 0;
  final ids = <String>{for (final task in late) task.id};
  final stamp = a._clock.now();
  await a._commit(<Task>[
    for (final task in a._tasks)
      if (ids.contains(task.id))
        task.copyWith(scheduledDate: now, dueDate: now, updatedAt: stamp)
      else
        task,
  ]);
  return ids.length;
}

Future<int> _actArchiveCompleted(TaskRepository a, int olderThanDays) async {
  final cutoff = DateX.addDays(a.today, -olderThanDays);
  final stamp = a._clock.now();
  final targets = <String>{
    for (final task in a._tasks)
      if (!task.isArchived &&
          task.isFinished &&
          (olderThanDays <= 0 ||
              !(task.completedAt ?? task.updatedAt).isAfter(cutoff)))
        task.id,
  };
  if (targets.isEmpty) return 0;
  await a._commit(<Task>[
    for (final task in a._tasks)
      if (targets.contains(task.id))
        task.copyWith(archivedAt: stamp, updatedAt: stamp)
      else
        task,
  ]);
  return targets.length;
}

Future<int> _actRunAutoArchive(TaskRepository a, bool enabled, int days) async {
  if (!enabled || days <= 0) return 0;
  final archived = await a.archiveCompleted(olderThanDays: days);
  if (archived > 0) await a._store.ensureDailyBackup(a._tasks);
  return archived;
}

/// Undo restores the list as it was before the action.
///
/// The one exception is the occurrence a completion created: if that copy has
/// been edited since (here, or by a change that arrived from another device),
/// undo takes the completion back but keeps the copy, because the edit is the
/// person's work and an undo is not allowed to delete it quietly. The rule is
/// the same either way for a copy nobody touched: it goes with the completion.
Future<void> _actUndo(TaskRepository a) async {
  if (a._undo.isEmpty) return;
  final entry = a._undo.removeLast();
  var restored = entry.tasks;
  final generatedId = entry.generatedId;
  if (generatedId != null) {
    final current = a.byId(generatedId);
    final untouched =
        current != null &&
        current.updatedAt.millisecondsSinceEpoch ==
            entry.generatedUpdatedAt?.millisecondsSinceEpoch;
    if (current != null && !untouched) {
      restored = <Task>[
        ...restored.where((task) => task.id != generatedId),
        current,
      ];
    }
  }
  a._tasks = restored;
  a._reindexSortOrder();
  a._notify();
  await a._persist();
}
