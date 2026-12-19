import 'dart:async';

import 'package:todo_tasks/core/services/clock.dart';
import 'package:todo_tasks/features/reminders/domain/entities/reminder_availability.dart';
import 'package:todo_tasks/features/reminders/domain/reminder_reconciler.dart';
import 'package:todo_tasks/features/reminders/domain/repositories/reminder_scheduler.dart';
import 'package:todo_tasks/features/reminders/domain/repositories/reminder_service.dart';
import 'package:todo_tasks/features/tasks/domain/repositories/tasks_repository.dart';

/// Keeps the device's reminders in step with the tasks.
///
/// One listener on the repository is enough for every source of change: an
/// edit here, a pull that landed from the cloud, an import, an undo, and a
/// completion that created the next occurrence all end in the same change
/// event. A start cancels whatever a previous run left behind and schedules
/// what today's tasks say, so a restart cannot resurrect a reminder for a task
/// that has since been finished or deleted.
class ReminderController implements ReminderService {
  ReminderController({
    required TasksRepository repository,
    required ReminderScheduler scheduler,
    required Clock clock,
    ReminderReconciler reconciler = const ReminderReconciler(),
  }) : _repository = repository,
       _scheduler = scheduler,
       _clock = clock,
       _reconciler = reconciler;

  final TasksRepository _repository;
  final ReminderScheduler _scheduler;
  final Clock _clock;
  final ReminderReconciler _reconciler;

  final Map<String, int> _scheduled = <String, int>{};
  final StreamController<String> _openRequests =
      StreamController<String>.broadcast();

  StreamSubscription<void>? _changes;
  StreamSubscription<String>? _opens;
  ReminderAvailability _availability = ReminderAvailability.unsupported;
  bool _running = false;
  bool _again = false;

  @override
  ReminderAvailability get availability => _availability;

  /// Task ids a notification tap asked to open.
  Stream<String> get openRequests => _openRequests.stream;

  /// The task a cold start was launched for, read once.
  Future<String?> takeLaunchTaskId() => _scheduler.takeLaunchTaskId();

  Future<void> start() async {
    await _scheduler.initialize();
    // Nothing from the last run survives: the rows may have moved on while the
    // app was closed, and a stale alarm cannot be told from a real one.
    await _scheduler.cancelAll();
    _scheduled.clear();
    _availability = await _scheduler.availability();
    _changes = _repository.changes.listen((_) => unawaited(refresh()));
    _opens = _scheduler.openedTaskIds.listen(_openRequests.add);
    await refresh();
  }

  @override
  Future<void> refresh() async {
    if (_running) {
      // A change that lands mid-run is not dropped; it is one more pass after.
      _again = true;
      return;
    }
    _running = true;
    try {
      _availability = await _scheduler.availability();
      final plan = _reconciler.plan(
        tasks: _repository.tasks,
        now: _clock.now(),
        scheduled: _scheduled,
      );
      for (final id in plan.toCancel) {
        await _scheduler.cancel(id);
        _scheduled.remove(id);
      }
      // A refused permission keeps the reminder in the task: the editor says it
      // will not appear on this device until the permission is on, and the next
      // refresh after the person grants it schedules everything waiting.
      if (!_availability.canDeliver) return;
      for (final reminder in plan.toSchedule) {
        await _scheduler.schedule(reminder, exact: _availability.isExact);
        _scheduled[reminder.taskId] = reminder.at.millisecondsSinceEpoch;
      }
    } finally {
      _running = false;
      if (_again) {
        _again = false;
        unawaited(refresh());
      }
    }
  }

  @override
  Future<ReminderAvailability> requestPermission() async {
    _availability = await _scheduler.requestPermission();
    await refresh();
    return _availability;
  }

  Future<void> dispose() async {
    await _changes?.cancel();
    await _opens?.cancel();
    await _openRequests.close();
  }
}
