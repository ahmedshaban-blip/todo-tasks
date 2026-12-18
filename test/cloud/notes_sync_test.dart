import 'package:flutter_test/flutter_test.dart';

import 'package:todo_tasks/features/sync/domain/entities/models.dart';
import 'package:todo_tasks/features/sync/domain/entities/sync_state.dart';
import 'package:todo_tasks/features/sync/domain/sync_engine.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';

/// Notes through the cloud: what a pull is allowed to overwrite, and what the
/// client does with the copy a push hands back.
void main() {
  const engine = SyncEngine();
  final nine = DateTime(2026, 12, 8, 9);
  final ten = DateTime(2026, 12, 8, 10);
  final eleven = DateTime(2026, 12, 8, 11);

  Task withNotes(String notes, {DateTime? updatedAt}) => Task(
    id: 't1',
    title: 'Call the bank',
    notes: notes,
    createdAt: DateTime(2026, 12, 1, 8),
    updatedAt: updatedAt ?? nine,
    sortIndex: 1,
  );

  SyncState state() => SyncState(
    ownerUserId: 'u_ahmed',
    ownerEmail: 'ahmed@example.com',
    cursor: 3,
    syncedUpdatedAt: const <String, int>{},
    knownIds: const <String>{'t1'},
  );

  test('a task keeps its notes through the wire shape', () {
    final wire = CloudTask(task: withNotes('two litres')).toWire();
    expect(CloudTask.fromJson(wire).task.notes, 'two litres');
  });

  test('wire timestamps are sent in UTC with Z suffix', () {
    final task = withNotes('two litres', updatedAt: ten).copyWith(
      completedAt: ten,
      archivedAt: eleven,
    );
    final wire = CloudTask(task: task).toWire();

    for (final field in <String>[
      'createdAt',
      'updatedAt',
      'completedAt',
      'archivedAt',
    ]) {
      final raw = wire[field] as String;
      expect(raw, endsWith('Z'), reason: '$field must be UTC ISO-8601');
    }

    final parsedUpdated = DateTime.parse(wire['updatedAt']! as String);
    expect(
      parsedUpdated.millisecondsSinceEpoch,
      task.updatedAt.millisecondsSinceEpoch,
    );
  });

  test('a pull of an older copy leaves the notes edited here alone', () {
    final plan = engine.applyPull(
      local: <Task>[withNotes('edited here', updatedAt: ten)],
      state: state(),
      page: TaskPage(
        tasks: <CloudTask>[CloudTask(task: withNotes('', updatedAt: nine))],
        cursor: 4,
        hasMore: false,
      ),
    );

    expect(plan.tasks.single.notes, 'edited here');
    expect(plan.updated, 0);
  });

  test('a pull of a newer copy wins, notes and all', () {
    final plan = engine.applyPull(
      local: <Task>[withNotes('edited here', updatedAt: ten)],
      state: state(),
      page: TaskPage(
        tasks: <CloudTask>[CloudTask(task: withNotes('', updatedAt: eleven))],
        cursor: 4,
        hasMore: false,
      ),
    );

    expect(plan.tasks.single.notes, isEmpty);
    expect(plan.updated, 1);
  });

  test('a push adopts the copy the server hands back', () {
    final pushed = withNotes('two litres', updatedAt: ten);
    final plan = engine.applyPush(
      local: <Task>[pushed],
      state: state(),
      result: PushResult(
        results: <PushItemResult>[
          PushItemResult(
            id: 't1',
            applied: true,
            // A server that stored the row without the notes.
            task: CloudTask(task: withNotes('', updatedAt: ten)),
          ),
        ],
      ),
      pushed: <String, Task>{'t1': pushed},
    );

    expect(plan.tasks.single.notes, isEmpty);
  });
}
