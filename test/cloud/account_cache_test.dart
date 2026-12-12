import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:todo_tasks/features/sync/data/account_cache.dart';
import 'package:todo_tasks/features/sync/domain/entities/sync_state.dart';
import 'package:todo_tasks/core/services/clock.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/data/datasources/task_store.dart';

import 'fakes.dart';

import 'package:todo_tasks/features/sync/data/datasources/sync_state_store.dart';

/// The local task file belongs to one account. These are the rules that keep
/// one account's rows away from another account, and keep a signed-out app from
/// showing rows it should not.
void main() {
  late Directory dir;
  late TaskStore store;
  late SyncStateStore stateStore;
  late AccountCache cache;
  final clock = FixedClock(DateTime(2026, 12, 8, 10, 0));

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('todo_cache_test');
    store = TaskStore(dataDir: dir, clock: clock);
    stateStore = SyncStateStore(dataDir: dir.path);
    cache = AccountCache(store: store, state: stateStore);
  });

  tearDown(() async {
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  Future<void> seed(String ownerId) async {
    await store.save(<Task>[
      syncedTask(id: 't1', title: 'Private to $ownerId'),
    ]);
    await stateStore.save(
      SyncState(
        ownerUserId: ownerId,
        ownerEmail: '$ownerId@example.com',
        knownIds: <String>{'t1'},
        syncedUpdatedAt: <String, int>{
          't1': DateTime(2026, 12, 8, 9).millisecondsSinceEpoch,
        },
      ),
    );
  }

  test('loads rows stamped for the signed-in account', () async {
    await seed('u_ahmed');

    final loaded = await cache.loadFor('u_ahmed');

    expect(loaded.tasks.single.title, 'Private to u_ahmed');
  });

  test('a file stamped for another account is cleared, not shown', () async {
    await seed('u_ahmed');

    final loaded = await cache.loadFor('u_other');

    expect(loaded.tasks, isEmpty);
    expect(await store.file.exists(), isFalse);
    expect((await stateStore.load()).ownerUserId, isNull);
  });

  test(
    'an explicit sign-out removes the tasks, the backups and the bookkeeping',
    () async {
      await seed('u_ahmed');
      await store.backupNow(<Task>[syncedTask(id: 't1')]);

      await cache.clear();

      expect(await store.file.exists(), isFalse);
      expect(await store.backupOfPrevious.exists(), isFalse);
      expect(await store.backupDir.exists(), isFalse);
      expect(await stateStore.file.exists(), isFalse);
      expect((await cache.loadFor(null)).tasks, isEmpty);
    },
  );

  test('an expired session keeps the local copy', () async {
    await seed('u_ahmed');

    // No user id: the tokens are gone, but nobody signed out.
    final loaded = await cache.loadFor(null);

    expect(loaded.tasks.single.title, 'Private to u_ahmed');
  });

  test('a file that was never bound to an account loads as before', () async {
    await store.save(<Task>[
      syncedTask(id: 't1', title: 'Written before any sign-in'),
    ]);

    final loaded = await cache.loadFor('u_ahmed');

    expect(loaded.tasks.single.title, 'Written before any sign-in');
  });

  test('binding stamps the rows for the account and keeps them', () async {
    await store.save(<Task>[syncedTask(id: 't1', title: 'Local first')]);

    final bound = await cache.bindTo(
      userId: 'u_ahmed',
      email: 'ahmed@example.com',
    );

    expect(bound.ownerUserId, 'u_ahmed');
    expect(bound.ownerEmail, 'ahmed@example.com');
    expect((await cache.loadFor('u_ahmed')).tasks.single.title, 'Local first');
  });

  test(
    'binding a different account removes the old rows and starts clean',
    () async {
      await seed('u_ahmed');

      final bound = await cache.bindTo(
        userId: 'u_other',
        email: 'other@example.com',
      );

      expect(bound.ownerUserId, 'u_other');
      expect(bound.cursor, 0);
      expect(bound.knownIds, isEmpty);
      expect(bound.syncedUpdatedAt, isEmpty);
      expect((await cache.loadFor('u_other')).tasks, isEmpty);
    },
  );
}
