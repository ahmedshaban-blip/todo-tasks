import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/sync/data/models.dart';
import 'package:todo_tasks/features/sync/data/sync_state.dart';

/// What one step of a sync changed, and the bookkeeping that goes with it.
class SyncPlan {
  const SyncPlan({
    required this.tasks,
    required this.state,
    this.added = 0,
    this.updated = 0,
    this.removed = 0,
    this.conflicts = 0,
    this.rejected = const <String>[],
  });

  final List<Task> tasks;
  final SyncState state;
  final int added;
  final int updated;
  final int removed;

  /// Items the server refused because it held a newer copy. The newer copy is
  /// the one that won, so this is a count of decisions, not of errors.
  final int conflicts;

  /// Refusals that were not conflicts: the server would not store the row at
  /// all. The messages are the server's own, shown to the person as the reason.
  final List<String> rejected;
}

/// The sync rules, as pure functions.
///
/// Nothing here opens a socket or touches a file, which is the point: the rules
/// that decide who wins a conflict, what a tombstone does, and which rows still
/// need pushing are the part that must be right, and they can be tested against
/// a scripted server in milliseconds.
class SyncEngine {
  const SyncEngine();

  /// Applies one page of a pull to the local rows.
  ///
  /// The rule is the server's own: the newer `updatedAt` wins. A tombstone wins
  /// when it is newer than the local copy, and a task deleted here is not
  /// resurrected by a pull that still carries the server's older row.
  SyncPlan applyPull({
    required List<Task> local,
    required SyncState state,
    required TaskPage page,
  }) {
    final byId = <String, Task>{for (final task in local) task.id: task};
    final deletedHere = pendingDeletes(local: local, state: state).toSet();
    final stamps = Map<String, int>.of(state.syncedUpdatedAt);
    final known = Set<String>.of(state.knownIds);
    var added = 0;
    var updated = 0;
    var removed = 0;

    for (final remote in page.tasks) {
      final id = remote.task.id;
      final existing = byId[id];

      if (remote.isDeleted) {
        if (existing == null) {
          // The server's tombstone for a row we do not have: remember only
          // that there is nothing left to push.
          known.remove(id);
          stamps.remove(id);
          continue;
        }
        if (remote.updatedAtMillis <=
            existing.updatedAt.millisecondsSinceEpoch) {
          // Edited here after the delete: the edit is the newer intent.
          continue;
        }
        byId.remove(id);
        known.remove(id);
        stamps.remove(id);
        removed++;
        continue;
      }

      if (deletedHere.contains(id)) {
        // Deleted here, not yet deleted there. Letting the pull put it back
        // would undo the delete on every sync.
        continue;
      }

      if (existing == null) {
        byId[id] = remote.task;
        known.add(id);
        stamps[id] = remote.updatedAtMillis;
        added++;
        continue;
      }

      if (remote.updatedAtMillis > existing.updatedAt.millisecondsSinceEpoch) {
        byId[id] = remote.task;
        known.add(id);
        stamps[id] = remote.updatedAtMillis;
        updated++;
      }
    }

    return SyncPlan(
      tasks: byId.values.toList(growable: false),
      state: state.copyWith(
        cursor: page.cursor,
        syncedUpdatedAt: stamps,
        knownIds: known,
      ),
      added: added,
      updated: updated,
      removed: removed,
    );
  }

  /// Rows that changed here since the server last agreed with them.
  List<Task> pendingPush({
    required List<Task> local,
    required SyncState state,
  }) {
    return <Task>[
      for (final task in local)
        if (state.syncedUpdatedAt[task.id] !=
            task.updatedAt.millisecondsSinceEpoch)
          task,
    ];
  }

  /// Tasks the server still has a row for that are gone from this computer.
  List<String> pendingDeletes({
    required List<Task> local,
    required SyncState state,
  }) {
    final localIds = <String>{for (final task in local) task.id};
    return <String>[
      for (final id in state.knownIds)
        if (!localIds.contains(id)) id,
    ];
  }

  /// Applies the answer to a batch push.
  ///
  /// [pushed] is what was sent, so a task edited while the request was in
  /// flight is not overwritten by the server's copy of the older version.
  SyncPlan applyPush({
    required List<Task> local,
    required SyncState state,
    required PushResult result,
    required Map<String, Task> pushed,
  }) {
    final byId = <String, Task>{for (final task in local) task.id: task};
    final stamps = Map<String, int>.of(state.syncedUpdatedAt);
    final known = Set<String>.of(state.knownIds);
    final rejected = <String>[];
    var updated = 0;
    var conflicts = 0;

    for (final item in result.results) {
      final id = item.id;
      final server = item.task;
      if (id == null) continue;

      if (item.applied) {
        if (server == null) continue;
        known.add(id);
        stamps[id] = server.task.updatedAt.millisecondsSinceEpoch;
        final current = byId[id];
        final sent = pushed[id];
        if (current != null &&
            sent != null &&
            current.updatedAt.millisecondsSinceEpoch ==
                sent.updatedAt.millisecondsSinceEpoch) {
          // Nothing changed here while it was in flight, so the stored copy is
          // the local one, in the server's own form.
          byId[id] = server.task;
          updated++;
        }
        continue;
      }

      if (server != null) {
        // A conflict: the server's copy is the newer one and it won.
        conflicts++;
        known.add(id);
        final current = byId[id];
        if (current == null ||
            server.task.updatedAt.millisecondsSinceEpoch >
                current.updatedAt.millisecondsSinceEpoch) {
          byId[id] = server.task;
          stamps[id] = server.task.updatedAt.millisecondsSinceEpoch;
        }
        continue;
      }

      rejected.add(item.message ?? item.error ?? 'refused');
    }

    return SyncPlan(
      tasks: byId.values.toList(growable: false),
      state: state.copyWith(syncedUpdatedAt: stamps, knownIds: known),
      updated: updated,
      conflicts: conflicts,
      rejected: rejected,
    );
  }

  /// Records that the server has accepted a delete.
  SyncPlan applyDelete({required SyncState state, required String id}) {
    final stamps = Map<String, int>.of(state.syncedUpdatedAt)..remove(id);
    final known = Set<String>.of(state.knownIds)..remove(id);
    return SyncPlan(
      tasks: const <Task>[],
      state: state.copyWith(syncedUpdatedAt: stamps, knownIds: known),
    );
  }
}
