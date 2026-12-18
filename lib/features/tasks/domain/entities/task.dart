import 'package:meta/meta.dart';

import 'package:todo_tasks/core/utils/list_equals.dart';

import 'package:todo_tasks/core/utils/date_x.dart';
import 'package:todo_tasks/features/tasks/domain/entities/checklist_item.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task_status.dart';

export 'package:todo_tasks/features/tasks/domain/entities/checklist_item.dart';
export 'package:todo_tasks/features/tasks/domain/entities/task_copy.dart';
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

  /// The file and cloud shape. Timestamps go out in UTC, so the server can
  /// never read a local wall clock as if it were UTC; [Task.fromJson] turns
  /// them back into local time, which is what the views group days by.
  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'title': title,
    'notes': notes,
    'scheduledDate': DateX.encode(scheduledDate),
    'dueDate': DateX.encode(dueDate),
    'status': status.name,
    'priority': priority.name,
    'tags': tags,
    'checklist': <Object?>[for (final item in checklist) item.toJson()],
    'createdAt': createdAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
    'completedAt': completedAt?.toUtc().toIso8601String(),
    'archivedAt': archivedAt?.toUtc().toIso8601String(),
    'sortIndex': sortIndex,
  };

  factory Task.fromJson(Map<String, Object?> json) {
    final id = json['id'];
    final title = json['title'];
    if (id is! String || id.isEmpty) {
      throw const FormatException('A task in this file has no id.');
    }
    if (title is! String) {
      throw const FormatException('A task in this file has no title.');
    }
    final rawTags = json['tags'];
    final rawChecklist = json['checklist'];
    final createdRaw = json['createdAt'];
    final updatedRaw = json['updatedAt'];
    final createdAt =
        _localStamp(createdRaw) ?? DateTime.fromMillisecondsSinceEpoch(0);
    return Task(
      id: id,
      title: title,
      notes: (json['notes'] as String?) ?? '',
      scheduledDate: DateX.decode(json['scheduledDate']),
      dueDate: DateX.decode(json['dueDate']),
      status: TaskStatusX.fromStorage(json['status']),
      priority: TaskPriorityX.fromStorage(json['priority']),
      tags: <String>[
        if (rawTags is List)
          for (final tag in rawTags)
            if (tag is String && tag.isNotEmpty) tag,
      ],
      checklist: <ChecklistItem>[
        if (rawChecklist is List)
          for (final item in rawChecklist)
            if (item is Map)
              ChecklistItem.fromJson(item.cast<String, Object?>()),
      ],
      createdAt: createdAt,
      updatedAt: _localStamp(updatedRaw) ?? createdAt,
      completedAt: _localStamp(json['completedAt']),
      archivedAt: _localStamp(json['archivedAt']),
      sortIndex: (json['sortIndex'] as num?)?.toInt() ?? 0,
    );
  }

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
      other.sortIndex == sortIndex;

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
  );

  @override
  String toString() => 'Task($id, "$title", ${status.name})';
}

/// Timestamps are UTC on the wire and local in the app, because the views put a
/// task in a day by the calendar day of the user's own clock. A stamp written
/// before the wire change carries no `Z`, is already local, and stays as it is.
DateTime? _localStamp(Object? raw) =>
    raw is String ? DateTime.tryParse(raw)?.toLocal() : null;
