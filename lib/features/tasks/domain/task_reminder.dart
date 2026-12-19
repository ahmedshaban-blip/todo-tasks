import 'package:todo_tasks/core/utils/date_x.dart';

/// A reminder is stored twice: the instant it fires, and its distance from the
/// task's own day.
///
/// The instant is what a device schedules. The distance is what makes the
/// reminder follow a repeating task: "the evening before, at 20:00" stays the
/// evening before and at 20:00 for the next occurrence, even across a daylight
/// saving change, instead of drifting to a fixed UTC offset.

/// Minutes from the local start of [scheduledDay] to [instant].
int reminderOffsetMinutes({
  required DateTime scheduledDay,
  required DateTime instant,
}) {
  final start = DateX.dateOnly(scheduledDay);
  return instant.difference(start).inMinutes;
}

/// The local instant [offsetMinutes] away from the start of [scheduledDay].
DateTime reminderInstant({
  required DateTime scheduledDay,
  required int offsetMinutes,
}) => DateX.dateOnly(scheduledDay).add(Duration(minutes: offsetMinutes));

/// The reminder of [task] expressed against a day, falling back to the task's
/// own dates when the stored offset is missing (a reminder set before the task
/// had a day, or a row written by an older build).
int? offsetForTask({
  required DateTime? scheduledDay,
  required DateTime? dueDay,
  required int? storedOffset,
  required DateTime? reminderAt,
}) {
  if (reminderAt == null) return null;
  if (storedOffset != null) return storedOffset;
  final base = scheduledDay ?? dueDay;
  if (base == null) return null;
  return reminderOffsetMinutes(scheduledDay: base, instant: reminderAt);
}
