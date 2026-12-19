import 'package:flutter_test/flutter_test.dart';
import 'package:todo_tasks/features/sync/domain/entities/models.dart';
import 'package:todo_tasks/features/sync/domain/entities/sync_state.dart';
import 'package:todo_tasks/features/sync/domain/sync_engine.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/domain/recurring_task.dart';

/// The new fields have to survive the wire, and a task completed on two devices
/// at once has to end up as one next copy, not two.
void main() {
  const engine = SyncEngine();
  final at = DateTime(2026, 12, 8, 9, 0);

  Task recurring({String id = 't1', DateTime? updatedAt}) => Task(
    id: id,
    title: 'Water the plants',
    scheduledDate: DateTime(2026, 12, 8),
    recurrence: Recurrence.daily,
    seriesId: id,
    recurrenceAnchor: DateTime(2026, 12, 8),
    reminderAt: DateTime(2026, 12, 8, 20).toUtc(),
    reminderOffsetMinutes: 20 * 60,
    createdAt: DateTime(2026, 12, 1, 8),
    updatedAt: updatedAt ?? at,
  );

  test('the reminder and the repeat survive the wire both ways', () {
    final task = recurring();
    final wire = CloudTask(task: task).toWire();
    expect(
      wire['reminderAt'],
      DateTime(2026, 12, 8, 20).toUtc().toIso8601String(),
    );
    expect(wire['reminderOffsetMinutes'], 20 * 60);
    expect(wire['recurrence'], 'daily');
    expect(wire['seriesId'], 't1');
    expect(wire['recurrenceAnchor'], '2026-12-08');

    final back = CloudTask.fromJson(wire).task;
    expect(back.reminderAt, task.reminderAt);
    expect(back.reminderOffsetMinutes, task.reminderOffsetMinutes);
    expect(back.recurrence, Recurrence.daily);
    expect(back.seriesId, 't1');
    expect(back.recurrenceAnchor, DateTime(2026, 12, 8));
  });

  test('a pull keeps the reminder the server stored', () {
    final remote = recurring(updatedAt: DateTime(2026, 12, 8, 9, 30));
    final plan = engine.applyPull(
      local: const <Task>[],
      state: const SyncState(
        ownerUserId: 'u_ahmed',
        ownerEmail: 'ahmed@example.com',
        cursor: 0,
        syncedUpdatedAt: <String, int>{},
        knownIds: <String>{},
      ),
      page: TaskPage(
        tasks: <CloudTask>[CloudTask(task: remote)],
        cursor: 4,
        hasMore: false,
      ),
    );
    expect(plan.tasks.single.reminderAt, remote.reminderAt);
    expect(plan.tasks.single.recurrence, Recurrence.daily);
  });

  test('two devices that completed the same task hold the same next copy', () {
    final done = recurring(updatedAt: at).copyWith(status: TaskStatus.done);
    final onThisDevice = nextOccurrenceOf(done, now: at, sortIndex: 2)!;
    final onTheOther = nextOccurrenceOf(done, now: at, sortIndex: 5)!;
    expect(onThisDevice.id, onTheOther.id);
  });

  test('the server row for that copy is one row, whichever device sent it', () {
    final done = recurring(updatedAt: at).copyWith(status: TaskStatus.done);
    final copy = nextOccurrenceOf(done, now: at, sortIndex: 2)!;
    // Both devices push; the server keys on the id, so the second write is an
    // update of the same row. What a pull returns is one row per id.
    final plan = engine.applyPull(
      local: <Task>[done, copy],
      state: SyncState(
        ownerUserId: 'u_ahmed',
        ownerEmail: 'ahmed@example.com',
        cursor: 0,
        syncedUpdatedAt: <String, int>{},
        knownIds: <String>{done.id, copy.id},
      ),
      page: TaskPage(
        tasks: <CloudTask>[CloudTask(task: done), CloudTask(task: copy)],
        cursor: 9,
        hasMore: false,
      ),
    );
    final copies = plan.tasks.where((task) => task.id == copy.id);
    expect(copies.length, 1);
    expect(plan.tasks.length, 2);
  });
}
