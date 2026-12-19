import 'package:todo_tasks/features/reminders/domain/entities/scheduled_reminder.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';

/// What the device should be holding, compared with what it holds.
class ReminderPlan {
  const ReminderPlan({
    this.toSchedule = const <ScheduledReminder>[],
    this.toCancel = const <String>[],
  });

  final List<ScheduledReminder> toSchedule;
  final List<String> toCancel;

  bool get isEmpty => toSchedule.isEmpty && toCancel.isEmpty;
}

/// The rule that decides which reminders a device should have.
///
/// It is a pure function of the tasks, the clock and what was last scheduled,
/// which is the part that has to be right: a reminder that outlives its task,
/// or one that fires for a task already done, is the failure people notice.
/// Nothing here touches a plugin.
class ReminderReconciler {
  const ReminderReconciler();

  /// [scheduled] maps a task id to the instant it was last scheduled for, so a
  /// reminder whose time moved is re-scheduled and one that did not is left
  /// alone.
  ReminderPlan plan({
    required List<Task> tasks,
    required DateTime now,
    required Map<String, int> scheduled,
  }) {
    final wanted = <String, ScheduledReminder>{};
    for (final task in tasks) {
      final at = task.reminderAt;
      if (at == null || task.isArchived || task.isFinished) continue;
      // A reminder whose moment has passed is not fired late: after a restart,
      // a sync or a week away, the person gets the next one, not a pile of
      // yesterday's.
      if (!at.isAfter(now)) continue;
      wanted[task.id] = ScheduledReminder(
        taskId: task.id,
        title: task.title,
        at: at,
      );
    }
    final toSchedule = <ScheduledReminder>[
      for (final reminder in wanted.values)
        if (scheduled[reminder.taskId] != reminder.at.millisecondsSinceEpoch)
          reminder,
    ];
    final toCancel = <String>[
      for (final id in scheduled.keys)
        if (!wanted.containsKey(id)) id,
    ];
    return ReminderPlan(toSchedule: toSchedule, toCancel: toCancel);
  }
}
