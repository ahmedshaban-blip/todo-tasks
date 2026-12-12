/// Where a task is in its life. Done and cancelled both finish a task, but they
/// are different outcomes, so they stay separate instead of collapsing into a
/// single boolean.
enum TaskStatus { notStarted, inProgress, done, cancelled }

enum TaskPriority { none, low, medium, high }

extension TaskStatusX on TaskStatus {
  bool get isFinished =>
      this == TaskStatus.done || this == TaskStatus.cancelled;

  static TaskStatus fromStorage(Object? value) {
    for (final status in TaskStatus.values) {
      if (status.name == value) return status;
    }
    return TaskStatus.notStarted;
  }
}

extension TaskPriorityX on TaskPriority {
  static TaskPriority fromStorage(Object? value) {
    for (final priority in TaskPriority.values) {
      if (priority.name == value) return priority;
    }
    return TaskPriority.none;
  }
}

/// One task. Immutable: every edit produces a new instance, which makes undo a
/// matter of keeping the previous list and makes tests readable.
