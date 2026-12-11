import 'package:flutter/foundation.dart';

import 'package:todo_tasks/core/date_x.dart';

/// Where a task is in its life. Done and cancelled both finish a task, but they
/// are different outcomes, so they stay separate instead of collapsing into a
/// single boolean.
enum TaskStatus { notStarted, inProgress, done, cancelled }

enum TaskPriority { none, low, medium, high }

extension TaskStatusX on TaskStatus {
  bool get isFinished => this == TaskStatus.done || this == TaskStatus.cancelled;

  static TaskStatus fromStorage(Object? value) {
    for (final status in TaskStatus.values) {
      if (status.name == value) return status;
    }
    return TaskStatus.notStarted;
  }
}

extension TaskPriorityX on TaskPriority {
  static TaskPriority fromStorage(Object? value) {
    for (final priority in TaskPriority.values) {
      if (priority.name == value) return priority;
    }
    return TaskPriority.none;
  }
}

@immutable
class ChecklistItem {
  const ChecklistItem({required this.id, required this.text, this.done = false});

  final String id;
  final String text;
  final bool done;

  ChecklistItem copyWith({String? text, bool? done}) => ChecklistItem(
        id: id,
        text: text ?? this.text,
        done: done ?? this.done,
      );

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'text': text,
        'done': done,
      };

  factory ChecklistItem.fromJson(Map<String, Object?> json) => ChecklistItem(
        id: (json['id'] as String?) ?? '',
        text: (json['text'] as String?) ?? '',
        done: json['done'] == true,
      );

  @override
  bool operator ==(Object other) =>
      other is ChecklistItem &&
      other.id == id &&
      other.text == text &&
      other.done == done;

  @override
  int get hashCode => Object.hash(id, text, done);

  @override
  String toString() => 'ChecklistItem($id, $text, done: $done)';
}

/// One task. Immutable: every edit produces a new instance, which makes undo a
/// matter of keeping the previous list and makes tests readable.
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

  Task copyWith({
    String? title,
    String? notes,
    DateTime? scheduledDate,
    bool clearScheduledDate = false,
    DateTime? dueDate,
    bool clearDueDate = false,
    TaskStatus? status,
    TaskPriority? priority,
    List<String>? tags,
    List<ChecklistItem>? checklist,
    DateTime? updatedAt,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    DateTime? archivedAt,
    bool clearArchivedAt = false,
    int? sortIndex,
  }) {
    return Task(
      id: id,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      scheduledDate: clearScheduledDate
          ? null
          : DateX.dateOnlyOrNull(scheduledDate ?? this.scheduledDate),
      dueDate:
          clearDueDate ? null : DateX.dateOnlyOrNull(dueDate ?? this.dueDate),
      status: status ?? this.status,
      priority: priority ?? this.priority,
      tags: tags ?? this.tags,
      checklist: checklist ?? this.checklist,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
      archivedAt: clearArchivedAt ? null : (archivedAt ?? this.archivedAt),
      sortIndex: sortIndex ?? this.sortIndex,
    );
  }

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
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'completedAt': completedAt?.toIso8601String(),
        'archivedAt': archivedAt?.toIso8601String(),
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
        DateTime.tryParse(createdRaw is String ? createdRaw : '') ??
            DateTime.fromMillisecondsSinceEpoch(0);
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
      updatedAt: DateTime.tryParse(updatedRaw is String ? updatedRaw : '') ??
          createdAt,
      completedAt: DateTime.tryParse((json['completedAt'] as String?) ?? ''),
      archivedAt: DateTime.tryParse((json['archivedAt'] as String?) ?? ''),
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
