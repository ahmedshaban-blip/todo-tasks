import 'package:flutter_test/flutter_test.dart';
import 'package:todo_tasks/features/sync/domain/entities/models.dart';
import 'package:todo_tasks/features/sync/domain/sync_engine.dart';
import 'package:todo_tasks/features/sync/domain/entities/sync_state.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';

import 'fakes.dart';

/// The sync rules, with no server and no files: what wins a conflict, what a
/// tombstone does, and which rows still need pushing.
void main() {
  const engine = SyncEngine();
  final nine = DateTime(2026, 12, 8, 9, 0);
  final ten = DateTime(2026, 12, 8, 10, 0);
  final eleven = DateTime(2026, 12, 8, 11, 0);

  TaskPage page(
    List<CloudTask> tasks, {
    int cursor = 5,
    bool hasMore = false,
  }) => TaskPage(tasks: tasks, cursor: cursor, hasMore: hasMore);

  SyncState stateWith({
    int cursor = 0,
    Map<String, int> stamps = const <String, int>{},
    Set<String> known = const <String>{},
  }) => SyncState(
    ownerUserId: 'u_ahmed',
    ownerEmail: 'ahmed@example.com',
    cursor: cursor,
    syncedUpdatedAt: stamps,
    knownIds: known,
  );

  group('pulling', () {
    test('adds a task the server has and this computer does not', () {
      final plan = engine.applyPull(
        local: const <Task>[],
        state: stateWith(),
        page: page(<CloudTask>[
          remoteTask(syncedTask(id: 't1', title: 'From the server')),
        ]),
      );

      expect(plan.tasks, hasLength(1));
      expect(plan.tasks.single.title, 'From the server');
      expect(plan.added, 1);
      expect(plan.state.knownIds, contains('t1'));
      expect(plan.state.syncedUpdatedAt['t1'], nine.millisecondsSinceEpoch);
    });

    test('keeps the copy edited here when it is the newer one', () {
      final plan = engine.applyPull(
        local: <Task>[
          syncedTask(id: 't1', title: 'Edited here', updatedAt: ten),
        ],
        state: stateWith(known: <String>{'t1'}),
        page: page(<CloudTask>[
          remoteTask(syncedTask(id: 't1', title: 'Older', updatedAt: nine)),
        ]),
      );

      expect(plan.tasks.single.title, 'Edited here');
      expect(plan.updated, 0);
      // Still different from what the server agreed to, so it goes up next.
      expect(
        engine.pendingPush(local: plan.tasks, state: plan.state),
        hasLength(1),
      );
    });

    test('takes the server copy when the server is the newer one', () {
      final plan = engine.applyPull(
        local: <Task>[syncedTask(id: 't1', title: 'Older', updatedAt: nine)],
        state: stateWith(known: <String>{'t1'}),
        page: page(<CloudTask>[
          remoteTask(syncedTask(id: 't1', title: 'Newer', updatedAt: ten)),
        ]),
      );

      expect(plan.tasks.single.title, 'Newer');
      expect(plan.updated, 1);
      expect(engine.pendingPush(local: plan.tasks, state: plan.state), isEmpty);
    });

    test('a tombstone from the server removes the row here', () {
      final plan = engine.applyPull(
        local: <Task>[syncedTask(id: 't1', updatedAt: nine)],
        state: stateWith(known: <String>{'t1'}),
        page: page(<CloudTask>[
          remoteTask(
            syncedTask(id: 't1', updatedAt: ten),
            deletedAt: ten,
          ),
        ]),
      );

      expect(plan.tasks, isEmpty);
      expect(plan.removed, 1);
      expect(plan.state.knownIds, isEmpty);
    });

    test('a tombstone older than an edit here does not delete the row', () {
      final plan = engine.applyPull(
        local: <Task>[syncedTask(id: 't1', updatedAt: eleven)],
        state: stateWith(known: <String>{'t1'}),
        page: page(<CloudTask>[
          remoteTask(
            syncedTask(id: 't1', updatedAt: ten),
            deletedAt: ten,
          ),
        ]),
      );

      expect(plan.tasks, hasLength(1));
      expect(plan.removed, 0);
    });

    test('a task deleted here is not brought back by a pull', () {
      // The server still has the row: the delete has not gone up yet.
      final plan = engine.applyPull(
        local: const <Task>[],
        state: stateWith(known: <String>{'t1'}),
        page: page(<CloudTask>[
          remoteTask(syncedTask(id: 't1', updatedAt: ten)),
        ]),
      );

      expect(plan.tasks, isEmpty);
      expect(
        engine.pendingDeletes(local: plan.tasks, state: plan.state),
        <String>['t1'],
      );
    });

    test('moves the cursor to the page it applied', () {
      final plan = engine.applyPull(
        local: const <Task>[],
        state: stateWith(cursor: 3),
        page: page(const <CloudTask>[], cursor: 9, hasMore: true),
      );

      expect(plan.state.cursor, 9);
    });
  });

  group('pushing', () {
    test('only rows changed since the server last agreed are sent', () {
      final untouched = syncedTask(id: 't1', updatedAt: nine);
      final changed = syncedTask(id: 't2', updatedAt: ten);
      final state = stateWith(
        known: <String>{'t1', 't2'},
        stamps: <String, int>{
          't1': nine.millisecondsSinceEpoch,
          't2': nine.millisecondsSinceEpoch,
        },
      );

      final pending = engine.pendingPush(
        local: <Task>[untouched, changed],
        state: state,
      );

      expect(pending.map((task) => task.id), <String>['t2']);
    });

    test('a pushed row is remembered with the server timestamp', () {
      final task = syncedTask(id: 't1', updatedAt: ten);
      final plan = engine.applyPush(
        local: <Task>[task],
        state: stateWith(),
        result: acceptAll(<CloudTask>[remoteTask(task)]),
        pushed: <String, Task>{'t1': task},
      );

      expect(plan.state.knownIds, contains('t1'));
      expect(plan.state.syncedUpdatedAt['t1'], ten.millisecondsSinceEpoch);
      expect(engine.pendingPush(local: plan.tasks, state: plan.state), isEmpty);
    });

    test('a row edited while the push was in flight is not overwritten', () {
      final sent = syncedTask(id: 't1', title: 'Sent', updatedAt: nine);
      final editedHere = syncedTask(
        id: 't1',
        title: 'Edited after sending',
        updatedAt: ten,
      );

      final plan = engine.applyPush(
        local: <Task>[editedHere],
        state: stateWith(),
        result: acceptAll(<CloudTask>[remoteTask(sent)]),
        pushed: <String, Task>{'t1': sent},
      );

      expect(plan.tasks.single.title, 'Edited after sending');
      expect(
        engine.pendingPush(local: plan.tasks, state: plan.state),
        hasLength(1),
      );
    });

    test('a conflict keeps the server copy and counts it', () {
      final here = syncedTask(id: 't1', title: 'Mine', updatedAt: nine);
      final there = syncedTask(id: 't1', title: 'Theirs', updatedAt: eleven);

      final plan = engine.applyPush(
        local: <Task>[here],
        state: stateWith(known: <String>{'t1'}),
        result: PushResult(
          results: <PushItemResult>[
            PushItemResult(
              id: 't1',
              applied: false,
              task: remoteTask(there),
              error: 'conflict',
              message: 'The server has a newer copy of this task.',
            ),
          ],
        ),
        pushed: <String, Task>{'t1': here},
      );

      expect(plan.conflicts, 1);
      expect(plan.tasks.single.title, 'Theirs');
      expect(engine.pendingPush(local: plan.tasks, state: plan.state), isEmpty);
    });

    test('a refusal keeps the row here and carries the server reason', () {
      final here = syncedTask(id: 't1', updatedAt: ten);

      final plan = engine.applyPush(
        local: <Task>[here],
        state: stateWith(),
        result: const PushResult(
          results: <PushItemResult>[
            PushItemResult(
              id: 't1',
              applied: false,
              error: 'invalid_title',
              message: 'A task needs a title.',
            ),
          ],
        ),
        pushed: <String, Task>{'t1': here},
      );

      expect(plan.rejected, <String>['A task needs a title.']);
      expect(plan.conflicts, 0);
      expect(plan.tasks.single.id, 't1');
      expect(
        engine.pendingPush(local: plan.tasks, state: plan.state),
        hasLength(1),
      );
    });

    test('a confirmed delete forgets the row', () {
      final state = stateWith(
        known: <String>{'t1'},
        stamps: <String, int>{'t1': ten.millisecondsSinceEpoch},
      );

      final plan = engine.applyDelete(state: state, id: 't1');

      expect(plan.state.knownIds, isEmpty);
      expect(plan.state.syncedUpdatedAt, isEmpty);
      expect(
        engine.pendingDeletes(local: const <Task>[], state: plan.state),
        isEmpty,
      );
    });
  });
}
