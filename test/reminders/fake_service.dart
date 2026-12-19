import 'package:todo_tasks/features/reminders/domain/entities/reminder_availability.dart';
import 'package:todo_tasks/features/reminders/domain/repositories/reminder_service.dart';

/// A reminder service that answers with what the test says a device would.
class FakeReminderService implements ReminderService {
  FakeReminderService({
    this.availability = const ReminderAvailability(
      permission: ReminderPermission.granted,
      precision: ReminderPrecision.exact,
    ),
    this.afterRequest,
  });

  @override
  ReminderAvailability availability;

  final ReminderAvailability? afterRequest;
  int permissionRequests = 0;
  int refreshes = 0;

  @override
  Future<ReminderAvailability> requestPermission() async {
    permissionRequests++;
    final next = afterRequest;
    if (next != null) availability = next;
    return availability;
  }

  @override
  Future<void> refresh() async {
    refreshes++;
  }
}
