import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/presentation/cubit/tasks_cubit.dart';

/// Every change a screen can make, forwarded to the repository that owns the
/// file. They live here rather than in the cubit's own file so the state and
/// the edits can each be read on one screen.
extension TasksCubitEdits on TasksCubit {
  Future<Task> add({
    required String title,
    String notes = '',
    DateTime? scheduledDate,
    DateTime? dueDate,
    TaskStatus status = TaskStatus.notStarted,
    TaskPriority priority = TaskPriority.none,
    List<String> tags = const <String>[],
    List<ChecklistItem> checklist = const <ChecklistItem>[],
    DateTime? reminderAt,
    int? reminderOffsetMinutes,
    Recurrence recurrence = Recurrence.none,
  }) => repository.add(
    title: title,
    notes: notes,
    scheduledDate: scheduledDate,
    dueDate: dueDate,
    status: status,
    priority: priority,
    tags: tags,
    checklist: checklist,
    reminderAt: reminderAt,
    reminderOffsetMinutes: reminderOffsetMinutes,
    recurrence: recurrence,
  );

  Future<void> update(Task task) => repository.update(task);

  Future<void> setStatus(String id, TaskStatus status) =>
      repository.setStatus(id, status);

  Future<void> toggleDone(String id) => repository.toggleDone(id);

  Future<void> setChecklistItem(String taskId, String itemId, bool done) =>
      repository.setChecklistItem(taskId, itemId, done);

  Future<void> addChecklistItem(String taskId, String text) =>
      repository.addChecklistItem(taskId, text);

  Future<void> removeChecklistItem(String taskId, String itemId) =>
      repository.removeChecklistItem(taskId, itemId);

  Future<void> archive(String id) => repository.archive(id);

  Future<void> unarchive(String id) => repository.unarchive(id);

  Future<void> delete(String id) => repository.delete(id);

  Future<void> moveToDay(String id, DateTime day) =>
      repository.moveToDay(id, day);

  Future<int> moveAllOverdueToToday() => repository.moveAllOverdueToToday();

  Future<int> archiveCompleted({int olderThanDays = 0}) =>
      repository.archiveCompleted(olderThanDays: olderThanDays);

  Future<void> undo() => repository.undo();

  String exportJson() => repository.exportJson();

  Future<int> importTasks(List<Task> incoming, {required bool replace}) =>
      repository.importTasks(incoming, replace: replace);

  Future<int> importJson(String source, {required bool replace}) =>
      repository.importJson(source, replace: replace);

  Future<void> backupNow() => repository.backupNow();

  Future<void> restoreBackup(String path) => repository.restoreBackup(path);

  void clearHistory() => repository.clearHistory();
}
