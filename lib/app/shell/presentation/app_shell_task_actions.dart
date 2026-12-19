part of 'app_shell.dart';

/// What the shell does to a task: add one, open one, change one, remove one.

Future<void> _actCreateTask(_ShellActions a) async {
  final draft = await a._dialogs.openEditor(
    scheduledDay: a._defaultScheduledDay(),
  );
  if (draft == null) return;
  final task = await a._repo.add(
    title: draft.title,
    notes: draft.notes,
    scheduledDate: draft.scheduledDate,
    dueDate: draft.dueDate,
    status: draft.status,
    priority: draft.priority,
    tags: draft.tags,
    checklist: draft.checklist,
    reminderAt: draft.reminderAt,
    reminderOffsetMinutes: draft.reminderOffsetMinutes,
    recurrence: draft.recurrence,
  );
  a._shell._mutate(() => a._shell._selectedId = task.id);
  a._dialogs.toast(a._l10n.taskAdded, onUndo: () => unawaited(a._repo.undo()));
}

Future<void> _actOpenEditor(_ShellActions a, Task task) async {
  final draft = await a._dialogs.openEditor(task: task);
  if (draft == null) return;
  await a._repo.update(
    task.copyWith(
      title: draft.title,
      notes: draft.notes,
      scheduledDate: draft.scheduledDate,
      clearScheduledDate: draft.scheduledDate == null,
      dueDate: draft.dueDate,
      clearDueDate: draft.dueDate == null,
      status: draft.status,
      priority: draft.priority,
      tags: draft.tags,
      checklist: draft.checklist,
      reminderAt: draft.reminderAt,
      clearReminder: draft.reminderAt == null,
      reminderOffsetMinutes: draft.reminderOffsetMinutes,
      recurrence: draft.recurrence,
    ),
  );
  a._dialogs.toast(a._l10n.saved, onUndo: () => unawaited(a._repo.undo()));
}

Future<void> _actEditSelected(_ShellActions a) async {
  final task = a._selectedTask();
  if (task == null) return;
  await a.openEditor(task);
}

Future<void> _actToggleSelectedDone(_ShellActions a) async {
  final task = a._selectedTask();
  if (task == null) return;
  a.toggleDone(task);
}

Future<void> _actDeleteSelected(_ShellActions a) async {
  final task = a._selectedTask();
  if (task == null) return;
  await a._delete(task);
}

Future<void> _actQuickAdd(_ShellActions a, QuickAddResult result) async {
  final task = await QuickAddTask(a._repo.repository)(
    result,
    defaultScheduledDay: a._defaultScheduledDay(),
  );
  if (task == null) return;
  a._shell._mutate(() => a._shell._selectedId = task.id);
  a._dialogs.toast(a._l10n.taskAdded, onUndo: () => unawaited(a._repo.undo()));
}

void _actToggleDone(_ShellActions a, Task task) {
  final wasFinished = task.isFinished;
  a._change(
    () => a._repo.toggleDone(task.id),
    wasFinished ? a._l10n.statusNotStarted : a._l10n.statusDone,
  );
}

Future<void> _actHandleAction(
  _ShellActions a,
  Task task,
  TaskAction action,
) async {
  switch (action) {
    case TaskAction.edit:
      await a.openEditor(task);
    case TaskAction.startProgress:
      a._setStatus(task, TaskStatus.inProgress, a._l10n.statusInProgress);
    case TaskAction.markDone:
      a._setStatus(task, TaskStatus.done, a._l10n.statusDone);
    case TaskAction.markCancelled:
      a._setStatus(task, TaskStatus.cancelled, a._l10n.statusCancelled);
    case TaskAction.markNotStarted:
      a._setStatus(task, TaskStatus.notStarted, a._l10n.statusNotStarted);
    case TaskAction.moveToToday:
      a._moveTo(task, a._repo.today, a._l10n.movedToToday);
    case TaskAction.moveToTomorrow:
      a._moveTo(task, DateX.addDays(a._repo.today, 1), a._l10n.movedToTomorrow);
    case TaskAction.pickDate:
      await a._pickDate(task);
    case TaskAction.archive:
      a._change(() => a._repo.archive(task.id), a._l10n.taskArchived);
    case TaskAction.unarchive:
      a._change(() => a._repo.unarchive(task.id), a._l10n.taskRestored);
    case TaskAction.delete:
      await a._delete(task);
  }
}

Future<void> _actMoveTaskToDay(
  _ShellActions a,
  String taskId,
  DateTime day,
) async {
  await a._repo.moveToDay(taskId, day);
  a._dialogs.toast(a._l10n.saved, onUndo: () => unawaited(a._repo.undo()));
}

Future<void> _actMoveAllOverdueToToday(_ShellActions a) async {
  final moved = await a._repo.moveAllOverdueToToday();
  if (moved == 0) return;
  a._dialogs.toast(a._l10n.tasksMoved, onUndo: () => unawaited(a._repo.undo()));
}

Future<void> _actArchiveAllCompleted(_ShellActions a) async {
  final count = a._repo.counts.completed;
  if (count == 0) return;
  final confirmed = await a._dialogs.confirmArchiveAll(count);
  if (!confirmed) return;
  final archived = await a._repo.archiveCompleted();
  a._dialogs.toast(
    a._l10n.archivedCount(archived),
    onUndo: () => unawaited(a._repo.undo()),
  );
}
