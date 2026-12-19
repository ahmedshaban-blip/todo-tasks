import 'package:todo_tasks/core/utils/date_x.dart';
import 'package:todo_tasks/features/tasks/domain/entities/recurrence.dart';

/// The calendar arithmetic behind a repeating task.
///
/// Every occurrence is counted from the series' anchor day, never from the
/// previous occurrence: a monthly task anchored on the 31st lands on the 28th
/// in February and back on the 31st in March, because March is the anchor plus
/// two months, not February plus one. Clamping in February would otherwise
/// lose the day the series was created on, for good.

/// [anchor] plus [months], clamped to the last day of a shorter month.
DateTime addMonthsClamped(DateTime anchor, int months) {
  final base = DateX.dateOnly(anchor);
  final firstOfTarget = DateTime(base.year, base.month + months, 1);
  final lastDay = DateTime(firstOfTarget.year, firstOfTarget.month + 1, 0).day;
  final day = base.day <= lastDay ? base.day : lastDay;
  return DateTime(firstOfTarget.year, firstOfTarget.month, day);
}

/// Occurrence number [index] of the series, counting the anchor as zero.
DateTime occurrenceAt(DateTime anchor, Recurrence recurrence, int index) {
  final base = DateX.dateOnly(anchor);
  return switch (recurrence) {
    Recurrence.daily => DateTime(base.year, base.month, base.day + index),
    Recurrence.weekly => DateTime(base.year, base.month, base.day + index * 7),
    Recurrence.monthly => addMonthsClamped(base, index),
    Recurrence.none => base,
  };
}

/// The first occurrence strictly after [after], or null when there is none.
///
/// The index is jumped to near the answer and then walked forward, so a task
/// left untouched for years costs a few steps rather than one per day.
DateTime? nextOccurrenceDate({
  required DateTime anchor,
  required Recurrence recurrence,
  required DateTime after,
}) {
  if (!recurrence.repeats) return null;
  final base = DateX.dateOnly(anchor);
  final limit = DateX.dateOnly(after);
  // A series that has not started yet begins on its anchor day, which is
  // itself the first occurrence.
  if (base.isAfter(limit)) return base;
  final elapsed = _wholeDays(base, limit);
  var index = switch (recurrence) {
    Recurrence.daily => elapsed,
    Recurrence.weekly => elapsed ~/ 7,
    Recurrence.monthly =>
      (limit.year - base.year) * 12 + (limit.month - base.month),
    Recurrence.none => 0,
  };
  if (index < 1) index = 1;
  var candidate = occurrenceAt(base, recurrence, index);
  var guard = 0;
  while (!candidate.isAfter(limit)) {
    index++;
    candidate = occurrenceAt(base, recurrence, index);
    // A rule that cannot move forward would spin here; nothing in the enum
    // can, so this only bounds a bug.
    if (++guard > 400) return null;
  }
  return candidate;
}

/// Days between two calendar days, counted on a fixed-length day so a daylight
/// saving change cannot make a day shorter than a day.
int _wholeDays(DateTime from, DateTime to) {
  final a = DateTime.utc(from.year, from.month, from.day);
  final b = DateTime.utc(to.year, to.month, to.day);
  return b.difference(a).inDays;
}
