import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/sync/domain/entities/sync_state.dart';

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
