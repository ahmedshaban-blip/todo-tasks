import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock.dart';
import '../../core/date_x.dart';
import '../../data/quick_add_parser.dart';
import '../../data/task.dart';
import '../../data/task_queries.dart';
import '../../data/task_repository.dart';
import '../../data/task_store.dart';
import '../../l10n/l10n.dart';
import '../../state/app_scope.dart';
import '../../state/app_settings.dart';
import '../../theme/app_colors.dart';
import '../date_labels.dart';
import '../dialogs/command_palette.dart';
import '../dialogs/confirm_dialog.dart';
import '../dialogs/settings_dialog.dart';
import '../dialogs/shortcuts_dialog.dart';
import '../dialogs/task_editor_dialog.dart';
import '../shortcuts/intents.dart';
import '../shortcuts/physical_shortcut.dart';
import '../task_action.dart';
import '../task_draft.dart';
import '../views/task_list_page.dart';
import '../widgets/bidi_text.dart';
import '../widgets/empty_state.dart';
import '../widgets/key_cap.dart';
import '../widgets/quick_add_field.dart';
import 'sidebar.dart';

part 'app_shell_actions.dart';
part 'app_shell_dialogs.dart';

/// The window: sidebar, header, quick add, list and status bar, plus every
/// keyboard action that acts on the current view.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  TaskView _view = TaskView.today;
  String _query = '';
  String? _selectedId;

  final FocusNode _pageFocus = FocusNode(debugLabel: 'shell');
  final FocusNode _searchFocus = FocusNode(debugLabel: 'search');
  final FocusNode _quickAddFocus = FocusNode(debugLabel: 'quick-add');
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final GlobalKey<TaskListPageState> _listKey = GlobalKey<TaskListPageState>();

  late final _ShellDialogs _dialogs = _ShellDialogs(this);
  late final _ShellActions _actions = _ShellActions(this, _dialogs);

  bool _startupNoticeShown = false;
  String? _shownError;

  TaskRepository get _repo => AppScope.of(context).repository;
  AppSettings get _settings => AppScope.of(context).settings;
  Clock get _clock => AppScope.of(context).clock;

  bool get _searching => _query.trim().isNotEmpty;

  /// Lets the behaviour class rebuild the shell after it changes state.
  void _mutate(VoidCallback action) => setState(action);

  void _clearSearch() {
    setState(() {
      _query = '';
      _searchController.clear();
    });
  }

  @override
  void dispose() {
    _dialogs.dispose();
    _pageFocus.dispose();
    _searchFocus.dispose();
    _quickAddFocus.dispose();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  List<Task> _visibleTasks() => _searching
      ? TaskQueries.search(_repo.tasks, _query)
      : TaskQueries.forView(_view, _repo.tasks, _repo.today);

  List<TaskGroup> _groupsFor(List<Task> visible) => _searching
      ? <TaskGroup>[TaskGroup(day: null, tasks: visible)]
      : TaskQueries.group(_view, visible, _repo.today);

  String? _effectiveSelection(List<Task> visible) {
    if (visible.isEmpty) return null;
    for (final task in visible) {
      if (task.id == _selectedId) return task.id;
    }
    return visible.first.id;
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        scope.repository,
        scope.settings,
      ]),
      builder: (context, _) => _buildShell(context),
    );
  }

  Widget _buildShell(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final repo = _repo;
    final settings = _settings;
    final visible = _visibleTasks();
    final groups = _groupsFor(visible);
    final selectedId = _effectiveSelection(visible);
    _scheduleMessages(context);

    return Shortcuts(
      shortcuts: _actions.shortcuts(),
      child: Actions(
        actions: _actions.actions(),
        child: Focus(
          autofocus: true,
          focusNode: _pageFocus,
          child: Scaffold(
            backgroundColor: colors.background,
            body: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Sidebar(
                  view: _view,
                  counts: repo.counts,
                  locale: settings.locale,
                  isDark: Theme.of(context).brightness == Brightness.dark,
                  onSelectView: _actions.selectView,
                  onAddTask: _actions.createTask,
                  onOpenSettings: () => unawaited(_dialogs.openSettings()),
                  onOpenPalette: () => unawaited(_actions.openPalette()),
                  onToggleTheme: () => unawaited(_actions.toggleTheme()),
                  onChangeLanguage: (locale) {
                    unawaited(settings.setLocale(locale));
                  },
                ),
                VerticalDivider(width: 1, color: colors.border),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _Header(
                        title: _searching
                            ? l10n.searchResultsFor(_query.trim())
                            : DateLabels.view(_view, l10n),
                        subtitle: l10n.tasksCount(visible.length),
                        searchController: _searchController,
                        searchFocus: _searchFocus,
                        onSearchChanged: (value) {
                          setState(() => _query = value);
                        },
                        onClearSearch: _clearSearch,
                        trailing: _bulkActionFor(l10n),
                      ),
                      if (_showsQuickAdd)
                        QuickAddField(
                          today: repo.today,
                          focusNode: _quickAddFocus,
                          onSubmit: _actions.quickAdd,
                        ),
                      Expanded(
                        child: TaskListPage(
                          key: _listKey,
                          groups: groups,
                          today: repo.today,
                          selectedId: selectedId,
                          emptyState: _emptyState(context),
                          controller: _scrollController,
                          showHeaders: !_searching && _view != TaskView.today &&
                              _view != TaskView.overdue,
                          draggable: !_searching && _view == TaskView.upcoming,
                          onDropOnDay: _view == TaskView.upcoming && !_searching
                              ? (day, taskId) =>
                                  _actions.moveTaskToDay(taskId, day)
                              : null,
                          onSelect: (task) {
                            setState(() => _selectedId = task.id);
                            _pageFocus.requestFocus();
                          },
                          onOpen: _actions.openEditor,
                          onToggleDone: (task) {
                            setState(() => _selectedId = task.id);
                            _actions.toggleDone(task);
                          },
                          onAction: _actions.handleAction,
                        ),
                      ),
                      _StatusBar(taskCount: visible.length),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  bool get _showsQuickAdd =>
      !_searching &&
      (_view == TaskView.today ||
          _view == TaskView.upcoming ||
          _view == TaskView.overdue);

  Widget _emptyState(BuildContext context) {
    final l10n = context.l10n;
    if (_searching) {
      return EmptyState(
        icon: Icons.search_off_rounded,
        message: l10n.emptySearch,
      );
    }
    return switch (_view) {
      TaskView.today =>
        EmptyState(icon: Icons.wb_sunny_outlined, message: l10n.emptyToday),
      TaskView.upcoming =>
        EmptyState(icon: Icons.calendar_month_outlined, message: l10n.emptyUpcoming),
      TaskView.completed =>
        EmptyState(icon: Icons.check_circle_outline, message: l10n.emptyCompleted),
      TaskView.overdue =>
        EmptyState(icon: Icons.done_all_rounded, message: l10n.emptyOverdue),
      TaskView.archived =>
        EmptyState(icon: Icons.inventory_2_outlined, message: l10n.emptyArchived),
    };
  }

  Widget? _bulkActionFor(AppLocalizations l10n) {
    if (_searching) return null;
    if (_view == TaskView.overdue && _repo.counts.overdue > 0) {
      return OutlinedButton.icon(
        onPressed: _actions.moveAllOverdueToToday,
        icon: const Icon(Icons.move_to_inbox_outlined, size: 16),
        label: Text(l10n.moveAllOverdueToToday),
      );
    }
    if (_view == TaskView.completed && _repo.counts.completed > 0) {
      return OutlinedButton.icon(
        onPressed: _actions.archiveAllCompleted,
        icon: const Icon(Icons.archive_outlined, size: 16),
        label: Text(l10n.archiveAllCompleted),
      );
    }
    return null;
  }

  void _scheduleMessages(BuildContext context) {
    final repo = _repo;
    final notice = repo.startupNotice;
    if (!_startupNoticeShown && notice != null) {
      _startupNoticeShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _dialogs.toast(notice);
      });
    }
    final error = repo.lastError;
    if (error != null && error != _shownError) {
      _shownError = error;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _dialogs.toast(error);
      });
    }
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.subtitle,
    required this.searchController,
    required this.searchFocus,
    required this.onSearchChanged,
    required this.onClearSearch,
    this.trailing,
  });

  final String title;
  final String subtitle;
  final TextEditingController searchController;
  final FocusNode searchFocus;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(22, 18, 22, 10),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                BidiText(title, maxLines: 1, style: textTheme.headlineSmall),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style:
                      textTheme.bodySmall?.copyWith(color: colors.textMuted),
                ),
              ],
            ),
          ),
          if (trailing != null) ...<Widget>[trailing!, const SizedBox(width: 12)],
          SizedBox(
            width: 280,
            child: TextField(
              controller: searchController,
              focusNode: searchFocus,
              onChanged: onSearchChanged,
              style: textTheme.bodyMedium,
              decoration: InputDecoration(
                hintText: l10n.searchHint,
                prefixIcon:
                    Icon(Icons.search, size: 17, color: colors.textMuted),
                suffixIcon: searchController.text.isEmpty
                    ? Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: Align(
                          alignment: AlignmentDirectional.centerEnd,
                          widthFactor: 1,
                          child: KeyCap(label: 'Ctrl+F'),
                        ),
                      )
                    : IconButton(
                        onPressed: onClearSearch,
                        icon: const Icon(Icons.close_rounded, size: 16),
                        color: colors.textMuted,
                        tooltip: l10n.clearSearch,
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBar extends StatelessWidget {
  const _StatusBar({required this.taskCount});

  final int taskCount;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;

    Widget hint(String key, String label) => Padding(
          padding: const EdgeInsetsDirectional.only(start: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              KeyCap(label: key),
              const SizedBox(width: 5),
              Text(
                label,
                style: textTheme.labelSmall?.copyWith(color: colors.textMuted),
              ),
            ],
          ),
        );

    return Container(
      height: 36,
      padding: const EdgeInsetsDirectional.fromSTEB(22, 0, 22, 0),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: Row(
        children: <Widget>[
          Text(
            l10n.tasksCount(taskCount),
            style: textTheme.labelSmall?.copyWith(color: colors.textMuted),
          ),
          const Spacer(),
          hint('Space', l10n.markDone),
          hint('Enter', l10n.edit),
          hint('Ctrl+K', l10n.commandPalette),
        ],
      ),
    );
  }
}
