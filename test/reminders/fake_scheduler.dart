import 'dart:async';

import 'package:todo_tasks/features/reminders/domain/entities/reminder_availability.dart';
import 'package:todo_tasks/features/reminders/domain/entities/scheduled_reminder.dart';
import 'package:todo_tasks/features/reminders/domain/repositories/reminder_scheduler.dart';

/// A device that records instead of notifying.
class FakeReminderScheduler implements ReminderScheduler {
  FakeReminderScheduler({
    this.permission = ReminderPermission.granted,
    this.precision = ReminderPrecision.exact,
  });

  ReminderPermission permission;
  ReminderPrecision precision;

  /// What the device is holding, by task id.
  final Map<String, ScheduledReminder> scheduled = <String, ScheduledReminder>{};

  /// Every schedule call, including the ones that replaced an earlier one.
  final List<ScheduledReminder> scheduleCalls = <ScheduledReminder>[];
  final List<String> cancelCalls = <String>[];
  int cancelAllCalls = 0;
  int permissionRequests = 0;
  int initializeCalls = 0;

  final StreamController<String> opens = StreamController<String>.broadcast();
  String? launchTaskId;

  @override
  Future<void> initialize() async {
    initializeCalls++;
  }

  @override
  Future<ReminderAvailability> availability() async =>
      ReminderAvailability(permission: permission, precision: precision);

  @override
  Future<ReminderAvailability> requestPermission() async {
    permissionRequests++;
    return availability();
  }

  @override
  Future<void> schedule(ScheduledReminder reminder, {required bool exact}) async {
    scheduleCalls.add(reminder);
    scheduled[reminder.taskId] = reminder;
  }

  @override
  Future<void> cancel(String taskId) async {
    cancelCalls.add(taskId);
    scheduled.remove(taskId);
  }

  @override
  Future<void> cancelAll() async {
    cancelAllCalls++;
    scheduled.clear();
  }

  @override
  Stream<String> get openedTaskIds => opens.stream;

  @override
  Future<String?> takeLaunchTaskId() async => launchTaskId;

  void tap(String taskId) => opens.add(taskId);
}
