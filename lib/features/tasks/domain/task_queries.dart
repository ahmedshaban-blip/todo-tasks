import 'package:todo_tasks/core/arabic_text.dart';
import 'package:todo_tasks/core/date_x.dart';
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
class TaskQueries {
  const TaskQueries._();

  static DateTime day(DateTime today) => DateX.dateOnly(today);

  static List<Task> forView(TaskView view, List<Task> all, DateTime today) {
    final now = day(today);
    switch (view) {
      case TaskView.today:
        return all.where((task) {
          if (!task.isActive) return false;
          final scheduled = task.scheduledDate;
          final due = task.dueDate;
          final scheduledToday = scheduled != null && !scheduled.isAfter(now);
          final dueToday = due != null && !due.isAfter(now);
          return scheduledToday || dueToday;
        }).toList()
          ..sort((a, b) => _compareToday(a, b, now));

      case TaskView.upcoming:
        return all.where((task) {
          if (!task.isActive) return false;
          return _nextDay(task, now) != null;
        }).toList()
          ..sort((a, b) {
            final dayA = _nextDay(a, now)!;
            final dayB = _nextDay(b, now)!;
            final byDay = dayA.compareTo(dayB);
            if (byDay != 0) return byDay;
            return compare(a, b);
          });

      case TaskView.overdue:
        return all.where((task) {
          final due = task.dueDate;
          return task.isActive && due != null && due.isBefore(now);
        }).toList()
          ..sort((a, b) {
            final byDue = a.dueDate!.compareTo(b.dueDate!);
            if (byDue != 0) return byDue;
            return compare(a, b);
          });

      case TaskView.completed:
        return all.where((task) => !task.isArchived && task.isFinished).toList()
          ..sort((a, b) {
            final byTime = _finishedAt(b).compareTo(_finishedAt(a));
            if (byTime != 0) return byTime;
            return compare(a, b);
          });

      case TaskView.archived:
        return all.where((task) => task.isArchived).toList()
          ..sort((a, b) {
            final byTime = (b.archivedAt ?? b.updatedAt)
                .compareTo(a.archivedAt ?? a.updatedAt);
            if (byTime != 0) return byTime;
            return compare(a, b);
          });
    }
  }

  static List<TaskGroup> group(
    TaskView view,
    List<Task> tasks,
    DateTime today,
  ) {
    final now = day(today);
    switch (view) {
      case TaskView.today:
        return <TaskGroup>[TaskGroup(day: now, tasks: tasks)];
      case TaskView.overdue:
        return <TaskGroup>[TaskGroup(day: null, tasks: tasks)];
      case TaskView.upcoming:
        return _groupBy(tasks, (task) => _nextDay(task, now), descending: false);
      case TaskView.completed:
        return _groupBy(tasks, (task) => DateX.dateOnly(_finishedAt(task)),
            descending: true);
      case TaskView.archived:
        return _groupBy(
            tasks,
            (task) => DateX.dateOnly(task.archivedAt ?? task.updatedAt),
            descending: true);
    }
  }

  static ViewCounts counts(List<Task> all, DateTime today) {
    final now = day(today);
    return ViewCounts(
      today: forView(TaskView.today, all, now).length,
      upcoming: forView(TaskView.upcoming, all, now).length,
      completed: forView(TaskView.completed, all, now).length,
      overdue: forView(TaskView.overdue, all, now).length,
      archived: forView(TaskView.archived, all, now).length,
    );
  }

  /// Whole days past the due date, or 0 when the task is not late.
  static int daysLate(Task task, DateTime today) {
    final due = task.dueDate;
    if (due == null) return 0;
    final late = DateX.daysBetween(due, today);
    return late > 0 && task.isActive ? late : 0;
  }

  /// Instant search across open, finished and archived tasks. Arabic is
  /// normalised on both sides so ة/ه, ى/ي, أ/ا and diacritics do not matter.
  static List<Task> search(List<Task> all, String query) {
    final needle = ArabicText.normalize(query);
    if (needle.isEmpty) return const <Task>[];
    final results = all.where((task) {
      if (ArabicText.matches(task.title, query)) return true;
      if (ArabicText.matches(task.notes, query)) return true;
      for (final tag in task.tags) {
        if (ArabicText.matches(tag, query)) return true;
      }
      return false;
    }).toList();
    results.sort((a, b) {
      final byTitle = a.title.length.compareTo(b.title.length);
      if (byTitle != 0) return byTitle;
      return a.title.compareTo(b.title);
    });
    return results;
  }

  /// Default ordering inside a day: high priority first, then the order tasks
  /// were added.
  static int compare(Task a, Task b) {
    final byPriority = b.priority.index.compareTo(a.priority.index);
    if (byPriority != 0) return byPriority;
    final byIndex = a.sortIndex.compareTo(b.sortIndex);
    if (byIndex != 0) return byIndex;
    return a.createdAt.compareTo(b.createdAt);
  }

  static int _compareToday(Task a, Task b, DateTime now) {
    final aLate = a.isOverdueOn(now);
    final bLate = b.isOverdueOn(now);
    if (aLate != bLate) return aLate ? -1 : 1;
    return compare(a, b);
  }

  static DateTime _finishedAt(Task task) =>
      task.completedAt ?? task.updatedAt;

  static DateTime? _nextDay(Task task, DateTime today) {
    final now = day(today);
    final candidates = <DateTime>[
      if (task.scheduledDate != null && task.scheduledDate!.isAfter(now))
        task.scheduledDate!,
      if (task.dueDate != null && task.dueDate!.isAfter(now)) task.dueDate!,
    ];
    if (candidates.isEmpty) return null;
    candidates.sort();
    return candidates.first;
  }

  static List<TaskGroup> _groupBy(
    List<Task> tasks,
    DateTime? Function(Task) dayOf, {
    required bool descending,
  }) {
    final buckets = <DateTime?, List<Task>>{};
    for (final task in tasks) {
      final key = dayOf(task);
      buckets.putIfAbsent(key, () => <Task>[]).add(task);
    }
    final keys = buckets.keys.toList()
      ..sort((a, b) {
        if (a == null && b == null) return 0;
        if (a == null) return 1;
        if (b == null) return -1;
        return descending ? b.compareTo(a) : a.compareTo(b);
      });
    return <TaskGroup>[
      for (final key in keys)
        TaskGroup(day: key, tasks: buckets[key]!),
    ];
  }
}
