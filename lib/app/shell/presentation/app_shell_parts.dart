part of 'app_shell.dart';

Widget _emptyStateFor({
  required bool searching,
  required TaskView view,
  required AppLocalizations l10n,
}) {
  if (searching) {
    return EmptyState(
      icon: Icons.search_off_rounded,
      message: l10n.emptySearch,
    );
  }
  return switch (view) {
    TaskView.today => EmptyState(
      icon: Icons.wb_sunny_outlined,
      message: l10n.emptyToday,
    ),
    TaskView.upcoming => EmptyState(
      icon: Icons.calendar_month_outlined,
      message: l10n.emptyUpcoming,
    ),
    TaskView.completed => EmptyState(
      icon: Icons.check_circle_outline,
      message: l10n.emptyCompleted,
    ),
    TaskView.overdue => EmptyState(
      icon: Icons.done_all_rounded,
      message: l10n.emptyOverdue,
    ),
    TaskView.archived => EmptyState(
      icon: Icons.inventory_2_outlined,
      message: l10n.emptyArchived,
    ),
  };
}

Widget? _bulkActionFor({
  required bool searching,
  required TaskView view,
  required ViewCounts counts,
  required AppLocalizations l10n,
  required VoidCallback onMoveAllOverdue,
  required VoidCallback onArchiveAllCompleted,
}) {
  if (searching) return null;
  if (view == TaskView.overdue && counts.overdue > 0) {
    return OutlinedButton.icon(
      onPressed: onMoveAllOverdue,
      icon: const Icon(Icons.move_to_inbox_outlined, size: 16),
      label: Text(l10n.moveAllOverdueToToday),
    );
  }
  if (view == TaskView.completed && counts.completed > 0) {
    return OutlinedButton.icon(
      onPressed: onArchiveAllCompleted,
      icon: const Icon(Icons.archive_outlined, size: 16),
      label: Text(l10n.archiveAllCompleted),
    );
  }
  return null;
}
