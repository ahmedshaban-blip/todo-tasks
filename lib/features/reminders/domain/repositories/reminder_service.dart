import 'package:todo_tasks/features/reminders/domain/entities/reminder_availability.dart';

/// What the screens are allowed to ask about reminders.
///
/// The editor reads [availability] to say what will really happen on this
/// device, and asks for the permission only when a reminder is first switched
/// on. [refresh] re-matches the device's schedule with the tasks.
abstract class ReminderService {
  ReminderAvailability get availability;

  Future<ReminderAvailability> requestPermission();

  Future<void> refresh();
}
