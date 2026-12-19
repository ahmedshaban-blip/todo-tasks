import 'package:flutter_test/flutter_test.dart';
import 'package:todo_tasks/features/reminders/domain/reminder_reconciler.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';

import '../helpers.dart';

void main() {
  const reconciler = ReminderReconciler();
  final now = DateTime(2026, 12, 8, 9, 30);

  Task withReminder(String id, DateTime at, {TaskStatus status = TaskStatus.notStarted, DateTime? archivedAt}) =>
      makeTask(id: id, title: 'Task $id', reminderAt: at, status: status, archivedAt: archivedAt);

  test('a future reminder on an open task is scheduled', () {
    final plan = reconciler.plan(
      tasks: <Task>[withReminder('t1', DateTime(2026, 12, 8, 20).toUtc())],
      now: now,
      scheduled: <String, int>{},
    );
    expect(plan.toSchedule.single.taskId, 't1');
    expect(plan.toCancel, isEmpty);
  });

  test('a reminder already in the past is never fired late', () {
    final plan = reconciler.plan(
      tasks: <Task>[withReminder('t1', DateTime(2026, 12, 8, 8).toUtc())],
      now: now,
      scheduled: <String, int>{},
    );
    expect(plan.toSchedule, isEmpty);
  });

  test('a finished, archived or deleted task keeps no reminder', () {
    final plan = reconciler.plan(
      tasks: <Task>[
        withReminder('done', DateTime(2026, 12, 8, 20).toUtc(), status: TaskStatus.done),
        withReminder('cancelled', DateTime(2026, 12, 8, 20).toUtc(), status: TaskStatus.cancelled),
        withReminder('archived', DateTime(2026, 12, 8, 20).toUtc(), archivedAt: DateTime(2026, 12, 7)),
      ],
      now: now,
      scheduled: <String, int>{
        'done': DateTime(2026, 12, 8, 20).toUtc().millisecondsSinceEpoch,
        'cancelled': DateTime(2026, 12, 8, 20).toUtc().millisecondsSinceEpoch,
        'archived': DateTime(2026, 12, 8, 20).toUtc().millisecondsSinceEpoch,
        'deleted': DateTime(2026, 12, 8, 20).toUtc().millisecondsSinceEpoch,
      },
    );
    expect(plan.toSchedule, isEmpty);
    expect(plan.toCancel.toSet(), <String>{'done', 'cancelled', 'archived', 'deleted'});
  });

  test('a reminder that moved is scheduled again', () {
    final at = DateTime(2026, 12, 8, 20).toUtc();
    final plan = reconciler.plan(
      tasks: <Task>[withReminder('t1', at)],
      now: now,
      scheduled: <String, int>{'t1': DateTime(2026, 12, 8, 18).toUtc().millisecondsSinceEpoch},
    );
    expect(plan.toSchedule.single.at, at);
    expect(plan.toCancel, isEmpty);
  });

  test('a reminder that did not move is left alone', () {
    final at = DateTime(2026, 12, 8, 20).toUtc();
    final plan = reconciler.plan(
      tasks: <Task>[withReminder('t1', at)],
      now: now,
      scheduled: <String, int>{'t1': at.millisecondsSinceEpoch},
    );
    expect(plan.isEmpty, isTrue);
  });

  test('a task with no reminder and nothing scheduled is nothing to do', () {
    final plan = reconciler.plan(
      tasks: <Task>[makeTask(id: 't1', scheduled: DateTime(2026, 12, 8))],
      now: now,
      scheduled: <String, int>{},
    );
    expect(plan.isEmpty, isTrue);
  });
}
