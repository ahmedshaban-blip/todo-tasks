part of 'task_repository.dart';

/// The changes a task can undergo, all through the repository commit path.

Future<Task> _actAdd(
  TaskRepository a,
  String title,
  String notes,
  DateTime? scheduledDate,
  DateTime? dueDate,
  TaskStatus status,
  TaskPriority priority,
  List<String> tags,
  List<ChecklistItem> checklist,
  DateTime? reminderAt,
  int? reminderOffsetMinutes,
  Recurrence recurrence,
) async {
  final now = a._clock.now();
  final task = Task(
    id: a._newId(),
    title: title.trim(),
    notes: notes.trim(),
    scheduledDate: DateX.dateOnlyOrNull(scheduledDate),
    dueDate: DateX.dateOnlyOrNull(dueDate),
    status: status,
    priority: priority,
    tags: a._cleanTags(tags),
    checklist: checklist,
    createdAt: now,
    updatedAt: now,
    completedAt: status.isFinished ? now : null,
    sortIndex: a._nextSortIndex++,
    reminderAt: reminderAt?.toUtc(),
    reminderOffsetMinutes: reminderOffsetMinutes,
    // A rule with no day to count from could never produce an occurrence, so
    // it is stored as a one-off instead of as a repeat that never repeats.
    recurrence: DateX.dateOnlyOrNull(scheduledDate) == null
        ? Recurrence.none
        : recurrence,
  );
  await a._commit(<Task>[...a._tasks, task]);
  return task;
}

Future<void> _actUpdate(TaskRepository a, Task task) async {
  final index = a._tasks.indexWhere((entry) => entry.id == task.id);
  if (index == -1) return;
  final previous = a._tasks[index];
  final now = a._clock.now();
  DateTime? completedAt;
  if (task.status.isFinished) {
    completedAt = previous.status.isFinished
        ? (previous.completedAt ?? now)
        : now;
  }
  final updated = task.copyWith(
    updatedAt: now,
    completedAt: completedAt,
    clearCompletedAt: !task.status.isFinished,
    tags: a._cleanTags(task.tags),
  );
  await _actCommitStatus(a, previous, updated);
}

/// Writes one task's new state, and with it the next occurrence of a repeating
/// task when this change is the completion that earns one.
Future<void> _actCommitStatus(
  TaskRepository a,
  Task before,
  Task after,
) async {
  Task? generated;
  if (!before.isFinished && after.status == TaskStatus.done) {
    final candidate = nextOccurrenceOf(
      after,
      now: a._clock.now(),
      sortIndex: a._nextSortIndex,
    );
    // The same occurrence can already be here: it was created here before an
    // undo, or a sync brought it from another device.
    if (candidate != null && a.byId(candidate.id) == null) {
      a._nextSortIndex = candidate.sortIndex + 1;
      generated = candidate;
    }
  }
  final next = <Task>[...a._tasks];
  final index = next.indexWhere((entry) => entry.id == after.id);
  if (index == -1) return;
  next[index] = after;
  if (generated != null) next.add(generated);
  await a._commit(next, generated: generated);
}

Future<void> _actSetStatus(
  TaskRepository a,
  String id,
  TaskStatus status,
) async {
  final task = a.byId(id);
  if (task == null) return;
  final now = a._clock.now();
  await _actCommitStatus(
    a,
    task,
    task.copyWith(
      status: status,
      updatedAt: now,
      completedAt: status.isFinished ? (task.completedAt ?? now) : null,
      clearCompletedAt: !status.isFinished,
    ),
  );
}

Future<void> _actToggleDone(TaskRepository a, String id) async {
  final task = a.byId(id);
  if (task == null) return;
  await a.setStatus(
    id,
    task.status.isFinished ? TaskStatus.notStarted : TaskStatus.done,
  );
}

Future<void> _actArchive(TaskRepository a, String id) async {
  final task = a.byId(id);
  if (task == null) return;
  await a._replace(
    task.copyWith(archivedAt: a._clock.now(), updatedAt: a._clock.now()),
  );
}

Future<void> _actUnarchive(TaskRepository a, String id) async {
  final task = a.byId(id);
  if (task == null) return;
  await a._replace(
    task.copyWith(clearArchivedAt: true, updatedAt: a._clock.now()),
  );
}

Future<void> _actDelete(TaskRepository a, String id) async {
  if (a.byId(id) == null) return;
  await a._commit(<Task>[
    for (final task in a._tasks)
      if (task.id != id) task,
  ]);
}

Future<void> _actMoveToDay(TaskRepository a, String id, DateTime day) async {
  final task = a.byId(id);
  if (task == null) return;
  final target = DateX.dateOnly(day);
  final due = task.dueDate;
  await a._replace(
    task.copyWith(
      scheduledDate: target,
      dueDate: due != null && due.isBefore(target) ? target : due,
      updatedAt: a._clock.now(),
    ),
  );
}
