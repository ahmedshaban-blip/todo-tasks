import 'package:todo_tasks/features/tasks/domain/entities/task.dart';

/// The five places a task can be seen, matching the sidebar.

enum TaskView { today, upcoming, completed, overdue, archived }

/// A run of tasks under one day heading. [day] is null for views that are not
/// grouped by day (Today, Overdue).

class TaskGroup {
  const TaskGroup({required this.day, required this.tasks});

  final DateTime? day;
  final List<Task> tasks;
}

class ViewCounts {
  const ViewCounts({
    required this.today,
    required this.upcoming,
    required this.completed,
    required this.overdue,
    required this.archived,
  });

  final int today;
  final int upcoming;
  final int completed;
  final int overdue;
  final int archived;

  int of(TaskView view) => switch (view) {
        TaskView.today => today,
        TaskView.upcoming => upcoming,
        TaskView.completed => completed,
        TaskView.overdue => overdue,
        TaskView.archived => archived,
      };

  static const ViewCounts empty = ViewCounts(
    today: 0,
    upcoming: 0,
    completed: 0,
    overdue: 0,
    archived: 0,
  );
}

/// All the filtering, grouping and ordering the views need, as pure functions
/// over a task list. Keeping this out of the widgets is what makes the views
/// testable without pumping a single frame.
