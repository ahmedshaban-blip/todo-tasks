import 'package:meta/meta.dart';

import 'package:todo_tasks/core/utils/list_equals.dart';

import 'package:todo_tasks/core/utils/date_x.dart';
import 'package:todo_tasks/features/tasks/domain/entities/checklist_item.dart';
import 'package:todo_tasks/features/tasks/domain/entities/recurrence.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task_json.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task_status.dart';

export 'package:todo_tasks/features/tasks/domain/entities/checklist_item.dart';
export 'package:todo_tasks/features/tasks/domain/entities/recurrence.dart';
export 'package:todo_tasks/features/tasks/domain/entities/task_copy.dart';
export 'package:todo_tasks/features/tasks/domain/entities/task_json.dart';
export 'package:todo_tasks/features/tasks/domain/entities/task_status.dart';

@immutable
class Task {
  const Task({
    required this.id,
    required this.title,
    this.notes = '',
    this.scheduledDate,
    this.dueDate,
    this.status = TaskStatus.notStarted,
    this.priority = TaskPriority.none,
    this.tags = const <String>[],
    this.checklist = const <ChecklistItem>[],
    required this.createdAt,
    required this.updatedAt,
    this.completedAt,
    this.archivedAt,
    this.sortIndex = 0,
    this.reminderAt,
    this.reminderOffsetMinutes,
    this.recurrence = Recurrence.none,
    this.seriesId,
    this.recurrenceAnchor,
  });

  final String id;
  final String title;
  final String notes;

  /// The day the task is planned for. This is what "assign a task to a specific
  /// day" means, and what the Today and Upcoming views read.
  final DateTime? scheduledDate;

  /// The day the task must be finished by. Overdue is about this date only.
  final DateTime? dueDate;

  final TaskStatus status;
  final TaskPriority priority;
  final List<String> tags;
  final List<ChecklistItem> checklist;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? completedAt;
  final DateTime? archivedAt;
  final int sortIndex;

  /// When to notify, as an instant in UTC. Null means the task has no reminder,
  /// which is the default and the case for every row written before reminders
  /// existed.
  final DateTime? reminderAt;

  /// How far the reminder sits from the start of the task's own day, in
  /// minutes, in the person's local zone. It is what lets a repeating task
  /// keep "the evening before at 20:00" as its day moves.
  final int? reminderOffsetMinutes;

  /// How often the task comes back. [Recurrence.none] for a one-off.
  final Recurrence recurrence;

  /// The first task of a repeating series, so every occurrence can name the
  /// series it belongs to even after that first row is gone.
  final String? seriesId;

  /// The day the series counts from. Kept rather than inferred, because a
  /// monthly series anchored on the 31st would lose its anchor in February.
  final DateTime? recurrenceAnchor;

  bool get hasReminder => reminderAt != null;

  bool get repeats => recurrence.repeats;

  bool get isArchived => archivedAt != null;

  bool get isFinished => status.isFinished;

  /// Open work that still belongs in Today, Upcoming or Overdue.
  bool get isActive => !isArchived && !isFinished;

  int get checklistDone => checklist.where((item) => item.done).length;

  bool get hasChecklist => checklist.isNotEmpty;

  bool isOverdueOn(DateTime today) {
    final due = dueDate;
    if (due == null) return false;
    return isActive && due.isBefore(DateX.dateOnly(today));
  }

  /// The day this task is placed on in day-grouped views.
  DateTime? get placedOn => scheduledDate ?? dueDate;

  /// The file and cloud shape, in task_json.dart so the table above reads as
  /// a table.
  Map<String, Object?> toJson() => taskToJson(this);

  factory Task.fromJson(Map<String, Object?> json) => taskFromJson(json);

  @override
  bool operator ==(Object other) =>
      other is Task &&
      other.id == id &&
      other.title == title &&
      other.notes == notes &&
      other.scheduledDate == scheduledDate &&
      other.dueDate == dueDate &&
      other.status == status &&
      other.priority == priority &&
      listEquals(other.tags, tags) &&
      listEquals(other.checklist, checklist) &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt &&
      other.completedAt == completedAt &&
      other.archivedAt == archivedAt &&
      other.sortIndex == sortIndex &&
      other.reminderAt == reminderAt &&
      other.reminderOffsetMinutes == reminderOffsetMinutes &&
      other.recurrence == recurrence &&
      other.seriesId == seriesId &&
      other.recurrenceAnchor == recurrenceAnchor;

  @override
  int get hashCode => Object.hash(
    id,
    title,
    notes,
    scheduledDate,
    dueDate,
    status,
    priority,
    Object.hashAll(tags),
    Object.hashAll(checklist),
    createdAt,
    updatedAt,
    completedAt,
    archivedAt,
    sortIndex,
    reminderAt,
    reminderOffsetMinutes,
    recurrence,
    seriesId,
    recurrenceAnchor,
  );

  @override
  String toString() => 'Task($id, "$title", ${status.name})';
}
