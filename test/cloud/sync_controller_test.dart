import 'package:flutter_test/flutter_test.dart';
import 'package:todo_tasks/features/sync/domain/entities/models.dart';
import 'package:todo_tasks/features/sync/presentation/sync_controller.dart';
import 'package:todo_tasks/features/sync/domain/entities/sync_state.dart';
import 'package:todo_tasks/features/tasks/data/datasources/task_store.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';

import 'fakes.dart';

/// The loop itself: pull, push the deletes, push the changes, and say what
/// happened. Every test runs against a real data folder and a scripted server.
void main() {
  test('a first sync brings the server tasks into the local file', () async {
    final h = await createCloudHarness(signedIn: storedSession());
    addTearDown(h.dispose);

    h.api.onPull = (cursor) async => TaskPage(
          tasks: <CloudTask>[
            remoteTask(syncedTask(id: 't1', title: 'From the server'), cursor: 4),
            remoteTask(syncedTask(id: 't2', title: 'Also from the server'), cursor: 5),
          ],
          cursor: 5,
          hasMore: false,
        );

    await h.sync.syncNow();

    expect(h.repo.tasks.map((task) => task.title),
        <String>['From the server', 'Also from the server']);
    expect((await h.stateStore.load()).cursor, 5);
    expect(h.sync.status.phase, SyncPhase.idle);
    expect(h.sync.status.lastSyncedAt, h.clock.now());
  });

  test('a pull that has more pages keeps going', () async {
    final h = await createCloudHarness(signedIn: storedSession());
    addTearDown(h.dispose);

    h.api.onPull = (cursor) async => cursor == 0
        ? TaskPage(
            tasks: <CloudTask>[
              remoteTask(syncedTask(id: 't1'), cursor: 3),
            ],
            cursor: 3,
            hasMore: true,
          )
        : TaskPage(
            tasks: <CloudTask>[
              remoteTask(syncedTask(id: 't2'), cursor: 7),
            ],
            cursor: 7,
            hasMore: false,
          );

    await h.sync.syncNow();

    expect(h.repo.tasks, hasLength(2));
    expect((await h.stateStore.load()).cursor, 7);
    expect(h.api.calls.where((call) => call.startsWith('pull:')),
        <String>['pull:0', 'pull:3']);
  });

  test('tasks written before signing in are pushed up', () async {
    final h = await createCloudHarness(
      tasks: <Task>[syncedTask(id: 't1', title: 'Local first')],
      signedIn: storedSession(),
    );
    addTearDown(h.dispose);

    h.api.onPush = (tasks) async => acceptAll(tasks);

    await h.sync.syncNow();

    expect(h.api.calls, contains('push:t1'));
    final state = await h.stateStore.load();
    expect(state.knownIds, contains('t1'));
    expect(h.sync.status.phase, SyncPhase.idle);
  });

  test('a delete here is sent as a delete and stays deleted', () async {
    final h = await createCloudHarness(
      tasks: <Task>[syncedTask(id: 't1')],
      signedIn: storedSession(),
    );
    addTearDown(h.dispose);
    // The server already has this row, so the delete has somewhere to go.
    await h.stateStore.save(SyncState(
      ownerUserId: 'u_ahmed',
      ownerEmail: 'ahmed@example.com',
      knownIds: <String>{'t1'},
    ));

    await h.repo.delete('t1');
    // The server still carries the row: a pull must not bring it back.
    h.api.onPull = (cursor) async => TaskPage(
          tasks: <CloudTask>[remoteTask(syncedTask(id: 't1'))],
          cursor: 9,
          hasMore: false,
        );

    await h.sync.syncNow();

    expect(h.repo.tasks, isEmpty);
    expect(h.api.calls, contains('delete:t1'));
    expect((await h.stateStore.load()).knownIds, isEmpty);
  });

  test('a conflict keeps the server copy and reports it', () async {
    final h = await createCloudHarness(
      tasks: <Task>[syncedTask(id: 't1', title: 'Mine')],
      signedIn: storedSession(),
    );
    addTearDown(h.dispose);

    final server = syncedTask(
      id: 't1',
      title: 'Theirs, newer',
      updatedAt: DateTime(2026, 12, 8, 11, 0),
    );
    h.api.onPush = (tasks) async => PushResult(results: <PushItemResult>[
          PushItemResult(
            id: 't1',
            applied: false,
            task: remoteTask(server),
            error: 'conflict',
            message: 'The server has a newer copy of this task.',
          ),
        ]);

    await h.sync.syncNow();

    expect(h.repo.tasks.single.title, 'Theirs, newer');
    expect(h.sync.status.conflicts, 1);
    expect(h.sync.status.phase, SyncPhase.idle);
  });

  test('a refused task stays here, is counted, and says why', () async {
    final h = await createCloudHarness(
      tasks: <Task>[syncedTask(id: 't1')],
      signedIn: storedSession(),
    );
    addTearDown(h.dispose);

    h.api.onPush = (tasks) async => const PushResult(results: <PushItemResult>[
          PushItemResult(
            id: 't1',
            applied: false,
            error: 'invalid_title',
            message: 'A task needs a title.',
          ),
        ]);

    await h.sync.syncNow();

    expect(h.repo.tasks, hasLength(1));
    expect(h.sync.status.phase, SyncPhase.error);
    expect(h.sync.status.failure, SyncFailure.rejected);
    expect(h.sync.status.detail, 'A task needs a title.');
    expect(h.sync.status.pendingCount, 1);
  });

  test('being offline says offline and leaves the local rows alone', () async {
    final h = await createCloudHarness(
      tasks: <Task>[syncedTask(id: 't1', title: 'Still here')],
      signedIn: storedSession(),
    );
    addTearDown(h.dispose);

    h.api.onPull = (cursor) async => throw const CloudException(
          kind: CloudErrorKind.offline,
          code: 'offline',
          message: 'No connection to the server.',
        );

    await h.sync.syncNow();

    expect(h.repo.tasks.single.title, 'Still here');
    expect(h.sync.status.phase, SyncPhase.offline);
    expect(h.sync.status.failure, SyncFailure.offline);
  });

  test('a server fault says error, with the server message', () async {
    final h = await createCloudHarness(signedIn: storedSession());
    addTearDown(h.dispose);

    h.api.onPull = (cursor) async => throw const CloudException(
          kind: CloudErrorKind.server,
          code: 'internal_error',
          message: 'Something went wrong on the server.',
          status: 500,
        );

    await h.sync.syncNow();

    expect(h.sync.status.phase, SyncPhase.error);
    expect(h.sync.status.failure, SyncFailure.server);
    expect(h.sync.status.detail, 'Something went wrong on the server.');
  });

  test('an expired session ends the sign-in but keeps the local rows', () async {
    final h = await createCloudHarness(
      tasks: <Task>[syncedTask(id: 't1', title: 'Mine')],
      signedIn: storedSession(),
    );
    addTearDown(h.dispose);

    h.api.onPull = (cursor) async => throw const CloudException(
          kind: CloudErrorKind.unauthorized,
          code: 'token_expired',
          message: 'Your session has expired. Sign in again.',
          status: 401,
        );
    h.api.onRefresh = (_) async => throw const CloudException(
          kind: CloudErrorKind.unauthorized,
          code: 'invalid_refresh_token',
          message: 'That session has ended. Sign in again.',
          status: 401,
        );

    await h.sync.syncNow();

    expect(h.session.isSignedIn, isFalse);
    expect(h.tokens.saved, isNull);
    expect(h.sync.status.phase, SyncPhase.signedOut);
    expect(h.repo.tasks.single.title, 'Mine');
    expect(await h.store.file.exists(), isTrue);
  });

  test('signing out removes the local copy, the backups and the tokens',
      () async {
    final h = await createCloudHarness(
      tasks: <Task>[syncedTask(id: 't1', title: 'Mine')],
      signedIn: storedSession(),
    );
    addTearDown(h.dispose);
    await h.store.backupNow(<Task>[syncedTask(id: 't1')]);

    await h.sync.signOut();

    expect(h.repo.tasks, isEmpty);
    expect(await h.store.file.exists(), isFalse);
    expect(await h.store.backupDir.exists(), isFalse);
    expect(await h.stateStore.file.exists(), isFalse);
    expect(h.tokens.saved, isNull);
    expect(h.sync.status.phase, SyncPhase.signedOut);
  });

  test('signing in as another account never shows the previous rows', () async {
    // Rows left by an earlier session, and no tokens.
    final h = await createCloudHarness(
      tasks: <Task>[syncedTask(id: 't_ahmed', title: 'Ahmed private')],
    );
    addTearDown(h.dispose);
    expect(h.repo.tasks.single.title, 'Ahmed private');

    h.api.onLogin = (_, _) async => authResult(id: 'u_sara', email: 'sara@example.com');
    h.api.onPull = (cursor) async => TaskPage(
          tasks: <CloudTask>[
            remoteTask(syncedTask(id: 't_sara', title: 'Sara task')),
          ],
          cursor: 2,
          hasMore: false,
        );

    await h.sync.signIn(email: 'sara@example.com', password: 'password1');
    await h.sync.signInWork;

    expect(h.repo.tasks.map((task) => task.title), <String>['Sara task']);
    expect((await h.stateStore.load()).ownerUserId, 'u_sara');
  });

  test('a sync while signed out does nothing and says so', () async {
    final h = await createCloudHarness();
    addTearDown(h.dispose);

    await h.sync.syncNow();

    expect(h.api.calls, isEmpty);
    expect(h.sync.status.phase, SyncPhase.signedOut);
  });
}
