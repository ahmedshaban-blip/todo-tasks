import 'package:todo_tasks/core/utils/date_x.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/domain/recurrence_dates.dart';
import 'package:todo_tasks/features/tasks/domain/task_reminder.dart';

/// The next copy of a repeating task, built when the current one is completed.
///
/// Two rules decide the shape of it. The date comes from the series' anchor
/// day, not from the moment the person pressed Done, and it is the first
/// occurrence after today, so finishing a daily task three days late produces
/// tomorrow's copy rather than three copies of the past. And the id is derived
/// from the series and the date, so two devices that complete the same task
/// offline write the same row and the sync merges them instead of showing the
/// same occurrence twice.

/// The id a given occurrence of a series always has.
String occurrenceId(String seriesId, DateTime day) {
  final month = day.month.toString().padLeft(2, '0');
  final dayOfMonth = day.day.toString().padLeft(2, '0');
  return '$seriesId:${day.year}-$month-$dayOfMonth';
}

/// Null when the task does not repeat, has no day to repeat from, or the next
/// occurrence is already here.
Task? nextOccurrenceOf(
  Task task, {
  required DateTime now,
  required int sortIndex,
}) {
  if (!task.recurrence.repeats) return null;
  final scheduled = task.scheduledDate;
  if (scheduled == null) return null;

  final today = DateX.dateOnly(now);
  final planned = DateX.dateOnly(scheduled);
  final anchor = DateX.dateOnly(task.recurrenceAnchor ?? planned);
  // A task completed early moves on from the day it was planned for; one
  // completed late moves on from today, never back into the past.
  final after = planned.isAfter(today) ? planned : today;
  final next = nextOccurrenceDate(
    anchor: anchor,
    recurrence: task.recurrence,
    after: after,
  );
  if (next == null) return null;

  final seriesId = task.seriesId ?? task.id;
  final due = task.dueDate;
  final reminder = _nextReminder(task, next, now);
  return Task(
    id: occurrenceId(seriesId, next),
    title: task.title,
    notes: task.notes,
    scheduledDate: next,
    dueDate: due == null
        ? null
        : DateX.addDays(next, DateX.daysBetween(planned, due)),
    status: TaskStatus.notStarted,
    priority: task.priority,
    tags: task.tags,
    checklist: <ChecklistItem>[
      for (final item in task.checklist) item.copyWith(done: false),
    ],
    createdAt: now,
    updatedAt: now,
    sortIndex: sortIndex,
    reminderAt: reminder.at,
    reminderOffsetMinutes: reminder.offset,
    recurrence: task.recurrence,
    seriesId: seriesId,
    recurrenceAnchor: anchor,
  );
}

/// The reminder carried onto the next occurrence: the same distance from the
/// task's day and the same local time of day. A reminder whose moment has
/// already passed is not created, so a late completion cannot schedule an
/// alert for yesterday.
({DateTime? at, int? offset}) _nextReminder(
  Task task,
  DateTime nextDay,
  DateTime now,
) {
  if (task.reminderAt == null) return (at: null, offset: null);
  final offset = offsetForTask(
    scheduledDay: task.scheduledDate,
    dueDay: task.dueDate,
    storedOffset: task.reminderOffsetMinutes,
    reminderAt: task.reminderAt,
  );
  if (offset == null) return (at: null, offset: null);
  final at = reminderInstant(scheduledDay: nextDay, offsetMinutes: offset);
  if (!at.isAfter(now)) return (at: null, offset: null);
  return (at: at.toUtc(), offset: offset);
}
