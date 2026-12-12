import 'dart:io';

import 'package:todo_tasks/core/storage/atomic_file.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/data/datasources/task_store.dart';
import 'package:todo_tasks/features/sync/domain/entities/sync_state.dart';
import 'package:todo_tasks/features/sync/data/datasources/sync_state_store.dart';

/// Ties the local task file to one account.
///
/// The file has one owner: the account whose rows it holds. Everything that
/// reads it goes through here, so a signed-out app, or a second account on the
/// same computer, cannot read rows that belong to someone else. The alternative
/// (keeping several accounts' rows side by side) would need a per-account file
/// and a migration of the existing one, and it would still have to answer the
/// same question at sign-out.
class AccountCache {
  AccountCache({required TaskStore store, required SyncStateStore state})
      : _store = store,
        _state = state;

  final TaskStore _store;
  final SyncStateStore _state;

  TaskStore get store => _store;

  /// The local rows, as long as they do not belong to a different account.
  ///
  /// A file stamped with one account is never handed to another: signing in as
  /// someone else clears it first, so the new account cannot inherit the old
  /// one's rows. Nobody signed in is not a different account, so an expired
  /// session keeps the local copy (the app is offline-first, and the rows are
  /// this computer's copy of the user's own tasks). An explicit sign-out clears
  /// the file instead of relying on this check.
  Future<StoreLoadResult> loadFor(String? userId) async {
    final current = await _state.load();
    final owner = current.ownerUserId;
    if (owner != null && userId != null && owner != userId) {
      await clear();
      return const StoreLoadResult(tasks: <Task>[]);
    }
    return _store.load();
  }

  /// Stamps the local rows as belonging to [userId].
  ///
  /// Rows already here stay when nobody owned them: they were written before
  /// the first sign-in, and the first sync pushes them up to the new account.
  /// Rows stamped for a different account never change hands; they are removed
  /// first, so a bug in the caller cannot hand one account's tasks to another.
  Future<SyncState> bindTo({required String userId, required String email}) async {
    final current = await _state.load();
    final sameAccount = current.ownerUserId == userId;
    if (!sameAccount && current.ownerUserId != null) {
      await clear();
    }
    final next = SyncState(
      ownerUserId: userId,
      ownerEmail: email,
      cursor: sameAccount ? current.cursor : 0,
      syncedUpdatedAt:
          sameAccount ? current.syncedUpdatedAt : const <String, int>{},
      knownIds: sameAccount ? current.knownIds : const <String>{},
      lastSyncedAt: sameAccount ? current.lastSyncedAt : null,
    );
    await _state.save(next);
    return next;
  }

  /// Removes the local copy of the account's tasks: the task file, its backup
  /// of the previous version, the dated backups, and the sync bookkeeping.
  Future<void> clear() async {
    final files = <File>[
      _store.file,
      AtomicFile(_store.file).backupFile,
      AtomicFile(_store.file).tempFile,
      _state.file,
      AtomicFile(_state.file).backupFile,
    ];
    for (final file in files) {
      try {
        if (await file.exists()) await file.delete();
      } on FileSystemException {
        // A file that will not delete is not a reason to stop clearing the
        // rest, and the next launch will try again.
      }
    }
    final backups = _store.backupDir;
    try {
      if (await backups.exists()) await backups.delete(recursive: true);
    } on FileSystemException {
      // Same as above.
    }
  }
}
