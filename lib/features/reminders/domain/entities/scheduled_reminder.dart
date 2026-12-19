import 'package:meta/meta.dart';

/// One reminder as the device is asked to hold it: which task, what to show,
/// and the instant to show it.
@immutable
class ScheduledReminder {
  const ScheduledReminder({
    required this.taskId,
    required this.title,
    required this.at,
  });

  final String taskId;
  final String title;

  /// The instant to fire, in UTC. The device converts it to the person's own
  /// zone when it shows it.
  final DateTime at;

  int get notificationId => notificationIdFor(taskId);

  @override
  bool operator ==(Object other) =>
      other is ScheduledReminder &&
      other.taskId == taskId &&
      other.title == title &&
      other.at == at;

  @override
  int get hashCode => Object.hash(taskId, title, at);

  @override
  String toString() => 'ScheduledReminder($taskId at $at)';
}

/// One notification per task, for as long as that task keeps its id.
///
/// The platform identifies a notification by an int, and tasks are identified
/// by strings, so the id is derived: the same task always gets the same
/// number, which is what lets a rescheduled reminder replace the old one
/// instead of leaving two behind. Two tasks colliding on one number would mean
/// the second silently replaces the first, so the hash is the 31-bit FNV-1a of
/// the whole id, and the reconciler cancels by task id as well.
int notificationIdFor(String taskId) {
  var hash = 0x811c9dc5;
  for (final unit in taskId.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return hash & 0x7fffffff;
}
