import 'package:todo_tasks/core/utils/date_x.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';

/// The file and cloud shape of a task.
///
/// It lives beside the entity rather than inside it so the entity stays a
/// table of fields that can be read on one screen. Every field the app adds is
/// optional on the way in, so a file written before it existed still loads.

Map<String, Object?> taskToJson(Task task) => <String, Object?>{
  'id': task.id,
  'title': task.title,
  'notes': task.notes,
  'scheduledDate': DateX.encode(task.scheduledDate),
  'dueDate': DateX.encode(task.dueDate),
  'status': task.status.name,
  'priority': task.priority.name,
  'tags': task.tags,
  'checklist': <Object?>[for (final item in task.checklist) item.toJson()],
  'createdAt': task.createdAt.toUtc().toIso8601String(),
  'updatedAt': task.updatedAt.toUtc().toIso8601String(),
  'completedAt': task.completedAt?.toUtc().toIso8601String(),
  'archivedAt': task.archivedAt?.toUtc().toIso8601String(),
  'sortIndex': task.sortIndex,
  'reminderAt': task.reminderAt?.toUtc().toIso8601String(),
  'reminderOffsetMinutes': task.reminderOffsetMinutes,
  'recurrence': task.recurrence.name,
  'seriesId': task.seriesId,
  'recurrenceAnchor': DateX.encode(task.recurrenceAnchor),
};

Task taskFromJson(Map<String, Object?> json) {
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
  final createdAt =
      _localStamp(json['createdAt']) ??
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
          if (item is Map) ChecklistItem.fromJson(item.cast<String, Object?>()),
    ],
    createdAt: createdAt,
    updatedAt: _localStamp(json['updatedAt']) ?? createdAt,
    completedAt: _localStamp(json['completedAt']),
    archivedAt: _localStamp(json['archivedAt']),
    sortIndex: (json['sortIndex'] as num?)?.toInt() ?? 0,
    reminderAt: _utcStamp(json['reminderAt']),
    reminderOffsetMinutes: (json['reminderOffsetMinutes'] as num?)?.toInt(),
    recurrence: RecurrenceX.fromStorage(json['recurrence']),
    seriesId: _nonEmpty(json['seriesId']),
    recurrenceAnchor: DateX.decode(json['recurrenceAnchor']),
  );
}

/// Timestamps are UTC on the wire and local in the app, because the views put a
/// task in a day by the calendar day of the user's own clock. A stamp written
/// before the wire change carries no `Z`, is already local, and stays as it is.
DateTime? _localStamp(Object? raw) =>
    raw is String ? DateTime.tryParse(raw)?.toLocal() : null;

/// A reminder is an instant, so it comes back as UTC. Anything else would make
/// the same reminder fire at a different wall-clock time on the next launch.
DateTime? _utcStamp(Object? raw) =>
    raw is String ? DateTime.tryParse(raw)?.toUtc() : null;

String? _nonEmpty(Object? raw) =>
    raw is String && raw.isNotEmpty ? raw : null;
