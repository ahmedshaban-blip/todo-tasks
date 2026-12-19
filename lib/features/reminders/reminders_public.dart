library;

/// The part of the reminders feature other features are allowed to use.
///
/// The task editor asks for the permission and reads what the device will do,
/// and the shell opens a task a notification pointed at. Both go through this
/// file, so reminders' widgets and its plugin code stay its own business.
export 'package:todo_tasks/features/reminders/domain/entities/reminder_availability.dart';
export 'package:todo_tasks/features/reminders/domain/repositories/reminder_service.dart';
export 'package:todo_tasks/features/reminders/presentation/reminder_controller.dart';
