import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/domain/task_queries.dart';

/// What the task screens are looking at, in one shape instead of a dozen
/// loose getters on a notifier.
sealed class TasksState {
  const TasksState();
}

/// Nothing has been read yet: the file is still being loaded.
class TasksLoading extends TasksState {
  const TasksLoading();
}

/// The list as it stands, with everything a screen needs to draw it.
class TasksReady extends TasksState {
  const TasksReady({
    required this.tasks,
    required this.counts,
    required this.canUndo,
    required this.today,
    this.lastError,
    this.startupNotice,
  });

  final List<Task> tasks;
  final ViewCounts counts;
  final bool canUndo;
  final DateTime today;

  /// Set when the last save failed, so the shell can say so instead of
  /// pretending the change was written.
  final String? lastError;

  /// Set when the task file had to be recovered from a backup at startup.
  final String? startupNotice;
}

/// The tasks could not be read at all.
class TasksFailed extends TasksState {
  const TasksFailed(this.message);

  final String message;
}
