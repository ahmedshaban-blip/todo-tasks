import 'package:flutter_test/flutter_test.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';

import '../helpers.dart';

void main() {
  late TestHarness harness;

  setUp(() async {
    harness = await createHarness(now: DateTime(2026, 12, 8, 9, 30));
  });

  tearDown(() async {
    if (await harness.dir.exists()) await harness.dir.delete(recursive: true);
  });

  Future<Task> addDaily() => harness.repo.add(
    title: 'Water the plants',
    scheduledDate: DateTime(2026, 12, 8),
    priority: TaskPriority.medium,
    tags: const <String>['home'],
    checklist: const <ChecklistItem>[
      ChecklistItem(id: 'c1', text: 'fill the can'),
    ],
    recurrence: Recurrence.daily,
  );

  test('completing a daily task creates exactly one copy for tomorrow', () async {
    final task = await addDaily();
    await harness.repo.setStatus(task.id, TaskStatus.done);

    final copies = harness.repo.tasks.where((t) => t.repeats && t.id != task.id);
    expect(copies.length, 1);
    final copy = copies.single;
    expect(copy.scheduledDate, DateTime(2026, 12, 9));
    expect(copy.id, '${task.id}:2026-12-09');
    expect(copy.status, TaskStatus.notStarted);
    expect(copy.seriesId, task.id);
    expect(copy.recurrenceAnchor, DateTime(2026, 12, 8));
    // The completed one stays in the log.
    expect(harness.repo.byId(task.id)!.status, TaskStatus.done);
  });

  test('completing twice in a row does not make a second copy', () async {
    final task = await addDaily();
    await harness.repo.setStatus(task.id, TaskStatus.done);
    final first = harness.repo.tasks.where((t) => t.id.startsWith(task.id)).length;
    // Completing the finished task again is the same state, so nothing is due.
    await harness.repo.setStatus(task.id, TaskStatus.done);
    expect(
      harness.repo.tasks.where((t) => t.id.startsWith(task.id)).length,
      first,
    );
  });

  test('a copy created twice offline is one row, not two', () async {
    final task = await addDaily();
    // The other device completed the same task and its copy arrived first.
    final otherDevice = makeTask(
      id: '${task.id}:2026-12-09',
      title: task.title,
      scheduled: DateTime(2026, 12, 9),
      recurrence: Recurrence.daily,
      seriesId: task.id,
      recurrenceAnchor: DateTime(2026, 12, 8),
      sortIndex: 99,
    );
    await harness.repo.replaceFromSync(<Task>[task, otherDevice]);
    await harness.repo.setStatus(task.id, TaskStatus.done);
    final copies = harness.repo.tasks.where((t) => t.id == otherDevice.id);
    expect(copies.length, 1);
  });

  test('undo takes the untouched copy back with the completion', () async {
    final task = await addDaily();
    await harness.repo.setStatus(task.id, TaskStatus.done);
    expect(harness.repo.tasks.length, 2);

    await harness.repo.undo();
    expect(harness.repo.tasks.length, 1);
    expect(harness.repo.byId(task.id)!.status, TaskStatus.notStarted);
  });

  test('undo keeps a copy that was edited after it was created', () async {
    final task = await addDaily();
    await harness.repo.setStatus(task.id, TaskStatus.done);
    final copyId = harness.repo.tasks.firstWhere((t) => t.id != task.id).id;

    // A change arrives from another device while the completion is still the
    // last thing this device did. A sync is not an undoable edit, so the
    // completion is still the top of the undo stack.
    final edited = harness.repo.byId(copyId)!.copyWith(
      notes: 'The balcony one too',
      updatedAt: DateTime(2026, 12, 8, 10),
    );
    await harness.repo.replaceFromSync(<Task>[
      harness.repo.byId(task.id)!,
      edited,
    ]);

    await harness.repo.undo();
    // The completion is undone...
    expect(harness.repo.byId(task.id)!.status, TaskStatus.notStarted);
    // ...and the edited copy is still here, with the edit.
    expect(harness.repo.byId(copyId)?.notes, 'The balcony one too');
  });

  test('cancelling a repeating task creates nothing', () async {
    final task = await addDaily();
    await harness.repo.setStatus(task.id, TaskStatus.cancelled);
    expect(harness.repo.tasks.length, 1);
  });

  test('the copy carries the reminder to the next day at the same time', () async {
    final task = await harness.repo.add(
      title: 'Pills',
      scheduledDate: DateTime(2026, 12, 8),
      reminderAt: DateTime(2026, 12, 8, 20).toUtc(),
      reminderOffsetMinutes: 20 * 60,
      recurrence: Recurrence.daily,
    );
    await harness.repo.setStatus(task.id, TaskStatus.done);
    final copy = harness.repo.tasks.firstWhere((t) => t.id != task.id);
    expect(copy.reminderAt, DateTime(2026, 12, 9, 20).toUtc());
    expect(copy.reminderOffsetMinutes, 20 * 60);
  });

  test('a repeat without a day is stored as a one-off', () async {
    final task = await harness.repo.add(
      title: 'Someday',
      recurrence: Recurrence.daily,
    );
    expect(task.recurrence, Recurrence.none);
  });
}
