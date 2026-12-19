import 'package:todo_tasks/features/tasks/domain/entities/task.dart';

/// What the editor dialog hands back: the values to write, without an id or
/// timestamps, which belong to the repository.
class TaskDraft {
  const TaskDraft({
    required this.title,
    this.notes = '',
    this.scheduledDate,
    this.dueDate,
    this.status = TaskStatus.notStarted,
    this.priority = TaskPriority.none,
    this.tags = const <String>[],
    this.checklist = const <ChecklistItem>[],
    this.reminderAt,
    this.reminderOffsetMinutes,
    this.recurrence = Recurrence.none,
  });

  final String title;
  final String notes;
  final DateTime? scheduledDate;
  final DateTime? dueDate;
  final TaskStatus status;
  final TaskPriority priority;
  final List<String> tags;
  final List<ChecklistItem> checklist;

  /// The instant to notify, in UTC, and its distance from the task's own day.
  final DateTime? reminderAt;
  final int? reminderOffsetMinutes;

  /// How often the task comes back.
  final Recurrence recurrence;

  bool get isValid => title.trim().isNotEmpty;
}
