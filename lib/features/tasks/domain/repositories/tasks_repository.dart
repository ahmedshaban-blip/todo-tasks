import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/domain/task_queries.dart';

/// Everything the screens are allowed to ask of the task store.
///
/// The screens depend on this, not on the class that reads the file, so the
/// way tasks are stored can change without a widget knowing. [changes] is how
/// a listener hears that something moved. A plain Dart stream, so the contract
/// and everything that implements it stay free of Flutter.
abstract class TasksRepository {
  /// Fires whenever the task list changes.
  Stream<void> get changes;

  List<Task> get tasks;

  /// Today, as the repository's clock sees it.
  DateTime get today;

  bool get canUndo;

  ViewCounts get counts;

  /// Set when the last save failed, so the shell can say so instead of
  /// pretending the change was written.
  String? get lastError;

  /// Set when the task file had to be recovered from a backup at startup.
  String? get startupNotice;

  Task? byId(String id);

  Future<Task> add({
    required String title,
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
  });

  Future<void> update(Task task);

  Future<void> setStatus(String id, TaskStatus status);

  Future<void> toggleDone(String id);

  Future<void> setChecklistItem(String taskId, String itemId, bool done);

  Future<void> addChecklistItem(String taskId, String text);

  Future<void> removeChecklistItem(String taskId, String itemId);

  Future<void> archive(String id);

  Future<void> unarchive(String id);

  Future<void> delete(String id);

  Future<void> moveToDay(String id, DateTime day);

  Future<int> moveAllOverdueToToday();

  Future<int> archiveCompleted({int olderThanDays});

  Future<int> runAutoArchive({required bool enabled, required int days});

  Future<void> undo();

  String exportJson();

  Future<int> importTasks(List<Task> incoming, {required bool replace});

  Future<int> importJson(String source, {required bool replace});

  Future<void> backupNow();

  Future<void> restoreBackup(String path);

  Future<void> clearLocalCopy();

  Future<void> replaceFromSync(List<Task> tasks);

  void clearHistory();
}
