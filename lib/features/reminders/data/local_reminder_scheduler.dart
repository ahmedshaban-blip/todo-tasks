import 'dart:async';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'package:todo_tasks/features/reminders/domain/entities/reminder_availability.dart';
import 'package:todo_tasks/features/reminders/domain/entities/scheduled_reminder.dart';
import 'package:todo_tasks/features/reminders/domain/repositories/reminder_scheduler.dart';

/// The Android notification service, wrapped so the rest of the app never
/// imports the plugin.
///
/// A reminder is scheduled as an absolute instant, so it fires at the moment it
/// was set for even if the phone's zone changes afterwards; the zone is only
/// used to describe that instant to the plugin.
class LocalReminderScheduler implements ReminderScheduler {
  LocalReminderScheduler({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const String channelId = 'task_reminders';
  static const String channelName = 'Task reminders';
  static const String channelDescription =
      'A reminder for a task, at the time you chose.';

  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDescription,
      importance: Importance.high,
      priority: Priority.high,
      category: AndroidNotificationCategory.reminder,
    ),
  );

  final FlutterLocalNotificationsPlugin _plugin;
  final StreamController<String> _opens = StreamController<String>.broadcast();
  bool _ready = false;

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  @override
  Future<void> initialize() async {
    if (_ready) return;
    tz_data.initializeTimeZones();
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } on Object {
      // The name of the zone is a convenience: the instant is what is
      // scheduled, so a lookup that fails leaves the time right.
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload != null && payload.isNotEmpty) _opens.add(payload);
      },
    );
    _ready = true;
  }

  @override
  Future<ReminderAvailability> availability() async {
    final android = _android;
    if (android == null) return ReminderAvailability.unsupported;
    final enabled = await android.areNotificationsEnabled() ?? false;
    final exact = await android.canScheduleExactNotifications() ?? false;
    return ReminderAvailability(
      permission: enabled
          ? ReminderPermission.granted
          : ReminderPermission.denied,
      precision: exact ? ReminderPrecision.exact : ReminderPrecision.inexact,
    );
  }

  @override
  Future<ReminderAvailability> requestPermission() async {
    final android = _android;
    if (android == null) return ReminderAvailability.unsupported;
    final granted = await android.requestNotificationsPermission() ?? false;
    if (!granted) return availability();
    // Android 12 and later can also withhold exact alarms. Asking is the only
    // way to find out, and the answer is read back rather than assumed.
    await android.requestExactAlarmsPermission();
    return availability();
  }

  @override
  Future<void> schedule(
    ScheduledReminder reminder, {
    required bool exact,
  }) async {
    await initialize();
    await _plugin.zonedSchedule(
      id: reminder.notificationId,
      title: reminder.title,
      scheduledDate: tz.TZDateTime.from(reminder.at, tz.local),
      notificationDetails: _details,
      androidScheduleMode: exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      payload: reminder.taskId,
    );
  }

  @override
  Future<void> cancel(String taskId) async {
    await _plugin.cancel(id: notificationIdFor(taskId));
  }

  @override
  Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }

  @override
  Stream<String> get openedTaskIds => _opens.stream;

  @override
  Future<String?> takeLaunchTaskId() async {
    await initialize();
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch == null || !launch.didNotificationLaunchApp) return null;
    final payload = launch.notificationResponse?.payload;
    return payload == null || payload.isEmpty ? null : payload;
  }
}
