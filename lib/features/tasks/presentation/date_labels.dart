import 'package:todo_tasks/core/utils/date_x.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/domain/task_queries.dart';
import 'package:todo_tasks/core/localization/l10n.dart';

/// Date wording for the interface: relative words where they read better than a
/// date, and a spelled-out date everywhere else. No numeric-only dates, so a
/// day is never mistaken for a month.
class DateLabels {
  const DateLabels._();

  static String day(
    DateTime date,
    DateTime today,
    AppLocalizations l10n, {
    required bool arabic,
  }) {
    final diff = DateX.daysBetween(today, date);
    return switch (diff) {
      0 => l10n.today,
      1 => l10n.tomorrow,
      -1 => l10n.yesterday,
      _ => DateNames.fullDate(date, arabic: arabic),
    };
  }

  static String heading(
    DateTime date,
    DateTime today,
    AppLocalizations l10n, {
    required bool arabic,
  }) {
    final diff = DateX.daysBetween(today, date);
    if (diff == 0 || diff == 1 || diff == -1) {
      return '${day(date, today, l10n, arabic: arabic)} · '
          '${DateNames.dayAndMonth(date, arabic: arabic)}';
    }
    return DateNames.fullDate(date, arabic: arabic);
  }

  static String weekday(DateTime date, {required bool arabic}) =>
      DateNames.weekday(date.weekday, arabic: arabic);

  static String priority(TaskPriority priority, AppLocalizations l10n) =>
      switch (priority) {
        TaskPriority.none => l10n.priorityNone,
        TaskPriority.low => l10n.priorityLow,
        TaskPriority.medium => l10n.priorityMedium,
        TaskPriority.high => l10n.priorityHigh,
      };

  static String status(TaskStatus status, AppLocalizations l10n) =>
      switch (status) {
        TaskStatus.notStarted => l10n.statusNotStarted,
        TaskStatus.inProgress => l10n.statusInProgress,
        TaskStatus.done => l10n.statusDone,
        TaskStatus.cancelled => l10n.statusCancelled,
      };

  static String view(TaskView view, AppLocalizations l10n) => switch (view) {
        TaskView.today => l10n.navToday,
        TaskView.upcoming => l10n.navUpcoming,
        TaskView.completed => l10n.navCompleted,
        TaskView.overdue => l10n.navOverdue,
        TaskView.archived => l10n.navArchived,
      };
}
