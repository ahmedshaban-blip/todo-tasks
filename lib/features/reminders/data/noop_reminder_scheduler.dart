import 'package:todo_tasks/features/reminders/domain/entities/reminder_availability.dart';
import 'package:todo_tasks/features/reminders/domain/entities/scheduled_reminder.dart';
import 'package:todo_tasks/features/reminders/domain/repositories/reminder_scheduler.dart';

/// The scheduler for a platform this release does not notify on.
///
/// Windows has no local notification in this version, and saying so is the
/// point: the reminder is still stored and shown in the editor, and nothing
/// here pretends a notification was scheduled.
class NoopReminderScheduler implements ReminderScheduler {
  const NoopReminderScheduler();

  @override
  Future<void> initialize() async {}

  @override
  Future<ReminderAvailability> availability() async =>
      ReminderAvailability.unsupported;

  @override
  Future<ReminderAvailability> requestPermission() async =>
      ReminderAvailability.unsupported;

  @override
  Future<void> schedule(ScheduledReminder reminder, {required bool exact}) async {}

  @override
  Future<void> cancel(String taskId) async {}

  @override
  Future<void> cancelAll() async {}

  @override
  Stream<String> get openedTaskIds => const Stream<String>.empty();

  @override
  Future<String?> takeLaunchTaskId() async => null;
}
