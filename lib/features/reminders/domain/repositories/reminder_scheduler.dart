import 'package:todo_tasks/features/reminders/domain/entities/reminder_availability.dart';
import 'package:todo_tasks/features/reminders/domain/entities/scheduled_reminder.dart';

/// The device's notification service, behind a contract.
///
/// Everything the app knows about the platform's scheduler goes through here,
/// so the task rules never import a plugin, and a test can hand in a scheduler
/// that records what it was asked to do.
abstract class ReminderScheduler {
  /// Prepares the platform service. Safe to call more than once.
  Future<void> initialize();

  /// What the device currently allows. Read, never assumed.
  Future<ReminderAvailability> availability();

  /// Asks for what is missing. The permission prompt belongs to the moment a
  /// reminder is first turned on, not to app start.
  Future<ReminderAvailability> requestPermission();

  Future<void> schedule(ScheduledReminder reminder, {required bool exact});

  Future<void> cancel(String taskId);

  /// Drops every reminder this app holds. Used at start, so a stale schedule
  /// from a previous run cannot survive a restart.
  Future<void> cancelAll();

  /// The task ids behind notification taps, while the app is running.
  Stream<String> get openedTaskIds;

  /// The task id a tap launched the app with, when it was started cold.
  Future<String?> takeLaunchTaskId();
}
