import 'package:todo_tasks/core/utils/date_x.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';

/// Every edit of a task produces a new one, so the copy is where the rules
/// about dates and cleared fields live.
extension TaskCopy on Task {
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
    DateTime? reminderAt,
    int? reminderOffsetMinutes,
    bool clearReminder = false,
    Recurrence? recurrence,
    String? seriesId,
    DateTime? recurrenceAnchor,
  }) {
    return Task(
      id: id,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      scheduledDate: clearScheduledDate
          ? null
          : DateX.dateOnlyOrNull(scheduledDate ?? this.scheduledDate),
      dueDate: clearDueDate
          ? null
          : DateX.dateOnlyOrNull(dueDate ?? this.dueDate),
      status: status ?? this.status,
      priority: priority ?? this.priority,
      tags: tags ?? this.tags,
      checklist: checklist ?? this.checklist,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
      archivedAt: clearArchivedAt ? null : (archivedAt ?? this.archivedAt),
      sortIndex: sortIndex ?? this.sortIndex,
      reminderAt: clearReminder
          ? null
          : (reminderAt ?? this.reminderAt)?.toUtc(),
      reminderOffsetMinutes: clearReminder
          ? null
          : (reminderOffsetMinutes ?? this.reminderOffsetMinutes),
      recurrence: recurrence ?? this.recurrence,
      seriesId: seriesId ?? this.seriesId,
      recurrenceAnchor: recurrenceAnchor ?? this.recurrenceAnchor,
    );
  }
}
