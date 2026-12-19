import 'package:flutter_test/flutter_test.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/domain/recurring_task.dart';

import '../helpers.dart';

void main() {
  final now = DateTime(2026, 12, 8, 21, 30);

  test('the next copy keeps the task and starts it clean', () {
    final task = makeTask(
      id: 't1',
      title: 'Water the plants',
      notes: 'The big one needs two cups',
      scheduled: DateTime(2026, 12, 8),
      due: DateTime(2026, 12, 10),
      priority: TaskPriority.high,
      tags: const <String>['home'],
      checklist: const <ChecklistItem>[
        ChecklistItem(id: 'c1', text: 'fill the can', done: true),
        ChecklistItem(id: 'c2', text: 'the balcony', done: true),
      ],
      status: TaskStatus.done,
      completedAt: now,
      recurrence: Recurrence.daily,
    );

    final next = nextOccurrenceOf(task, now: now, sortIndex: 7)!;
    expect(next.title, task.title);
    expect(next.notes, task.notes);
    expect(next.priority, TaskPriority.high);
    expect(next.tags, <String>['home']);
    expect(next.checklist.map((item) => item.done), <bool>[false, false]);
    expect(next.status, TaskStatus.notStarted);
    expect(next.completedAt, isNull);
    expect(next.sortIndex, 7);
    // The due date keeps its distance from the scheduled day.
    expect(next.scheduledDate, DateTime(2026, 12, 9));
    expect(next.dueDate, DateTime(2026, 12, 11));
    expect(next.recurrence, Recurrence.daily);
    expect(next.seriesId, 't1');
    expect(next.recurrenceAnchor, DateTime(2026, 12, 8));
  });

  test('the id is the series and the day, so two devices agree', () {
    final task = makeTask(
      id: 't1',
      scheduled: DateTime(2026, 12, 8),
      recurrence: Recurrence.daily,
    );
    final first = nextOccurrenceOf(task, now: now, sortIndex: 1)!;
    final again = nextOccurrenceOf(task, now: now, sortIndex: 9)!;
    expect(first.id, 't1:2026-12-09');
    expect(again.id, first.id);
  });

  test('a late completion moves on from today, not from the missed day', () {
    final task = makeTask(
      id: 't1',
      scheduled: DateTime(2026, 12, 1),
      recurrence: Recurrence.daily,
    );
    final next = nextOccurrenceOf(task, now: now, sortIndex: 1)!;
    expect(next.scheduledDate, DateTime(2026, 12, 9));
  });

  test('a task completed early moves on from the day it was planned for', () {
    final task = makeTask(
      id: 't1',
      scheduled: DateTime(2026, 12, 12),
      recurrence: Recurrence.weekly,
    );
    final next = nextOccurrenceOf(task, now: now, sortIndex: 1)!;
    expect(next.scheduledDate, DateTime(2026, 12, 19));
  });

  test('the reminder keeps its distance and its local time', () {
    final task = makeTask(
      id: 't1',
      scheduled: DateTime(2026, 12, 8),
      recurrence: Recurrence.daily,
      reminderAt: DateTime(2026, 12, 8, 20).toUtc(),
      reminderOffsetMinutes: 20 * 60,
    );
    final next = nextOccurrenceOf(task, now: now, sortIndex: 1)!;
    expect(next.reminderAt, DateTime(2026, 12, 9, 20).toUtc());
    expect(next.reminderOffsetMinutes, 20 * 60);
  });

  test('a reminder already in the past is not carried onto the next copy', () {
    final task = makeTask(
      id: 't1',
      scheduled: DateTime(2026, 12, 8),
      recurrence: Recurrence.daily,
      // An hour before now, and the next copy is tomorrow, so the reminder
      // would be tomorrow at 08:00: still ahead. Move it behind instead.
      reminderAt: DateTime(2026, 12, 8, 9).toUtc(),
      reminderOffsetMinutes: 9 * 60,
    );
    final next = nextOccurrenceOf(task, now: now, sortIndex: 1)!;
    expect(next.reminderAt, DateTime(2026, 12, 9, 9).toUtc());

    final stale = makeTask(
      id: 't2',
      scheduled: DateTime(2026, 12, 8),
      recurrence: Recurrence.daily,
      reminderAt: DateTime(2026, 12, 8, 9).toUtc(),
      reminderOffsetMinutes: -14 * 60,
    );
    final later = nextOccurrenceOf(stale, now: now, sortIndex: 1)!;
    expect(later.reminderAt, isNull);
    expect(later.reminderOffsetMinutes, isNull);
  });

  test('a one-off task produces nothing', () {
    final task = makeTask(id: 't1', scheduled: DateTime(2026, 12, 8));
    expect(nextOccurrenceOf(task, now: now, sortIndex: 1), isNull);
  });

  test('a repeat with no day produces nothing', () {
    final task = makeTask(id: 't1', recurrence: Recurrence.daily);
    expect(nextOccurrenceOf(task, now: now, sortIndex: 1), isNull);
  });
}
