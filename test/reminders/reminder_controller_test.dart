import 'package:flutter_test/flutter_test.dart';
import 'package:todo_tasks/features/reminders/domain/entities/reminder_availability.dart';
import 'package:todo_tasks/features/reminders/presentation/reminder_controller.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';

import '../helpers.dart';
import 'fake_scheduler.dart';

void main() {
  late TestHarness harness;
  late FakeReminderScheduler scheduler;

  Future<ReminderController> start({
    DateTime? now,
    FakeReminderScheduler? device,
  }) async {
    harness = await createHarness(now: now ?? DateTime(2026, 12, 8, 9, 30));
    scheduler = device ?? FakeReminderScheduler();
    final controller = ReminderController(
      repository: harness.repo,
      scheduler: scheduler,
      clock: harness.clock,
    );
    await controller.start();
    return controller;
  }

  tearDown(() async {
    if (await harness.dir.exists()) await harness.dir.delete(recursive: true);
  });

  test('a start clears the last run and schedules what is still ahead', () async {
    final controller = await start();
    final task = await harness.repo.add(
      title: 'Call the bank',
      scheduledDate: DateTime(2026, 12, 8),
      reminderAt: DateTime(2026, 12, 8, 20).toUtc(),
      reminderOffsetMinutes: 20 * 60,
    );
    await pumpEventQueue();
    expect(scheduler.cancelAllCalls, 1);
    expect(scheduler.scheduled.keys, <String>[task.id]);
    await controller.dispose();
  });

  test('completing a task cancels its reminder', () async {
    final controller = await start();
    final task = await harness.repo.add(
      title: 'Call the bank',
      scheduledDate: DateTime(2026, 12, 8),
      reminderAt: DateTime(2026, 12, 8, 20).toUtc(),
    );
    await pumpEventQueue();
    expect(scheduler.scheduled.containsKey(task.id), isTrue);

    await harness.repo.setStatus(task.id, TaskStatus.done);
    await pumpEventQueue();
    expect(scheduler.scheduled.containsKey(task.id), isFalse);
    expect(scheduler.cancelCalls, contains(task.id));
    await controller.dispose();
  });

  test('undo puts the reminder back', () async {
    final controller = await start();
    final task = await harness.repo.add(
      title: 'Call the bank',
      scheduledDate: DateTime(2026, 12, 8),
      reminderAt: DateTime(2026, 12, 8, 20).toUtc(),
    );
    await pumpEventQueue();
    await harness.repo.setStatus(task.id, TaskStatus.done);
    await pumpEventQueue();
    await harness.repo.undo();
    await pumpEventQueue();
    expect(scheduler.scheduled.containsKey(task.id), isTrue);
    await controller.dispose();
  });

  test('a refused permission schedules nothing and says so', () async {
    final controller = await start(
      device: FakeReminderScheduler(permission: ReminderPermission.denied),
    );
    await harness.repo.add(
      title: 'Call the bank',
      scheduledDate: DateTime(2026, 12, 8),
      reminderAt: DateTime(2026, 12, 8, 20).toUtc(),
    );
    await pumpEventQueue();
    expect(scheduler.scheduled, isEmpty);
    expect(controller.availability.canDeliver, isFalse);
    await controller.dispose();
  });

  test('an inexact alarm is scheduled as inexact, not promised as exact',
      () async {
    final controller = await start(
      device: FakeReminderScheduler(precision: ReminderPrecision.inexact),
    );
    await harness.repo.add(
      title: 'Call the bank',
      scheduledDate: DateTime(2026, 12, 8),
      reminderAt: DateTime(2026, 12, 8, 20).toUtc(),
    );
    await pumpEventQueue();
    expect(controller.availability.isExact, isFalse);
    expect(scheduler.scheduled.length, 1);
    await controller.dispose();
  });

  test('a sync that removes a task removes its reminder', () async {
    final controller = await start();
    final task = await harness.repo.add(
      title: 'Call the bank',
      scheduledDate: DateTime(2026, 12, 8),
      reminderAt: DateTime(2026, 12, 8, 20).toUtc(),
    );
    await pumpEventQueue();
    await harness.repo.replaceFromSync(const <Task>[]);
    await pumpEventQueue();
    expect(scheduler.scheduled, isEmpty);
    expect(scheduler.cancelCalls, contains(task.id));
    await controller.dispose();
  });

  test('a notification tap asks the shell to open that task', () async {
    final controller = await start();
    final seen = <String>[];
    final sub = controller.openRequests.listen(seen.add);
    scheduler.tap('t1');
    await pumpEventQueue();
    expect(seen, <String>['t1']);
    await sub.cancel();
    await controller.dispose();
  });
}
