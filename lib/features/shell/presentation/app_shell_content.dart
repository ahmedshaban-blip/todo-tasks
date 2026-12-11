part of 'app_shell.dart';

/// Everything to the right of the sidebar: the header, the quick add, the
/// list and the status bar.
class _ShellContent extends StatelessWidget {
  const _ShellContent({
    required this.shell,
    required this.compact,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onSelect,
    required this.onToggleDone,
  });

  final _AppShellState shell;
  final bool compact;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<Task> onSelect;
  final ValueChanged<Task> onToggleDone;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final repo = shell._repo;
    final cloud = AppScope.of(context).cloud;
    final visible = _visibleTasks(shell);
    final groups = _groupsFor(shell, visible);
    final selectedId = _effectiveSelection(shell, visible);
    return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _Header(
              title: shell._searching
                  ? l10n.searchResultsFor(shell._query.trim())
                  : DateLabels.view(shell._view, l10n),
              subtitle: l10n.tasksCount(visible.length),
              searchController: shell._searchController,
              searchFocus: shell._searchFocus,
              onSearchChanged: onSearchChanged,
              onClearSearch: onClearSearch,
              trailing: _bulkActionFor(
                searching: shell._searching,
                view: shell._view,
                counts: repo.counts,
                l10n: l10n,
                onMoveAllOverdue: shell._actions.moveAllOverdueToToday,
                onArchiveAllCompleted: shell._actions.archiveAllCompleted,
              ),
              syncChip: compact ? _compactSyncChip(shell._dialogs, cloud) : null,
              compact: compact,
              onOpenMenu: compact
                  ? () => shell._scaffoldKey.currentState?.openDrawer()
                  : null,
            ),
            if (shell._showsQuickAdd)
              QuickAddField(
                today: repo.today,
                focusNode: shell._quickAddFocus,
                onSubmit: shell._actions.quickAdd,
              ),
            Expanded(
              child: TaskListPage(
                key: shell._listKey,
                groups: groups,
                today: repo.today,
                selectedId: selectedId,
                emptyState: _emptyStateFor(
                  searching: shell._searching,
                  view: shell._view,
                  l10n: l10n,
                ),
                controller: shell._scrollController,
                showHeaders: !shell._searching &&
                    shell._view != TaskView.today &&
                    shell._view != TaskView.overdue,
                draggable: !compact &&
                    !shell._searching &&
                    shell._view == TaskView.upcoming,
                onDropOnDay: !compact && shell._view == TaskView.upcoming && !shell._searching
                    ? (day, taskId) => shell._actions.moveTaskToDay(taskId, day)
                    : null,
                onSelect: onSelect,
                onOpen: shell._actions.openEditor,
                onToggleDone: onToggleDone,
                onAction: shell._actions.handleAction,
              ),
            ),
            if (!compact) _StatusBar(taskCount: visible.length),
          ],
        );
  }
}

/// On a desktop the sidebar is always on screen, so the account row at its
/// foot always says whether the cloud has this device's tasks. On a phone
/// that sidebar is a drawer, so the same chip sits beside the search field
/// in the compact header instead of being two taps away.
Widget? _compactSyncChip(_ShellDialogs dialogs, CloudServices? cloud) {
  if (cloud == null) return null;
  return ListenableBuilder(
    listenable: Listenable.merge(<Listenable>[cloud.session, cloud.sync]),
    builder: (context, _) {
      if (cloud.session.user == null) return const SizedBox.shrink();
      return SyncStatusChip(
        status: cloud.sync.status,
        onTap: () => unawaited(dialogs.syncNow()),
      );
    },
  );
}

List<Task> _visibleTasks(_AppShellState shell) => shell._searching
    ? TaskQueries.search(shell._repo.tasks, shell._query)
    : TaskQueries.forView(shell._view, shell._repo.tasks, shell._repo.today);

List<TaskGroup> _groupsFor(_AppShellState shell, List<Task> visible) => shell._searching
    ? <TaskGroup>[TaskGroup(day: null, tasks: visible)]
    : TaskQueries.group(shell._view, visible, shell._repo.today);

String? _effectiveSelection(_AppShellState shell, List<Task> visible) {
  if (visible.isEmpty) return null;
  for (final task in visible) {
    if (task.id == shell._selectedId) return task.id;
  }
  return visible.first.id;
}
