import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/clock.dart';
import 'package:todo_tasks/core/date_x.dart';
import 'package:todo_tasks/features/sync/domain/cloud_services.dart';
import 'package:todo_tasks/features/tasks/domain/quick_add_parser.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/domain/task_queries.dart';
import 'package:todo_tasks/features/tasks/presentation/cubit/tasks_cubit.dart';
import 'package:todo_tasks/features/tasks/presentation/cubit/tasks_cubit_edits.dart';
import 'package:todo_tasks/features/tasks/presentation/cubit/tasks_state.dart';
import 'package:todo_tasks/features/tasks/data/task_store.dart';
import 'package:todo_tasks/core/l10n/l10n.dart';
import 'package:todo_tasks/core/di/app_scope.dart';
import 'package:todo_tasks/features/settings/domain/app_settings.dart';
import 'package:todo_tasks/core/theme/app_colors.dart';
import 'package:todo_tasks/features/auth/presentation/sign_in_page.dart';
import 'package:todo_tasks/features/tasks/presentation/date_labels.dart';
import 'package:todo_tasks/features/shell/presentation/command_palette.dart';
import 'package:todo_tasks/core/widgets/confirm_dialog.dart';
import 'package:todo_tasks/features/settings/presentation/settings_dialog.dart';
import 'package:todo_tasks/features/shell/presentation/shortcuts_dialog.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/editor/task_editor_dialog.dart';
import 'package:todo_tasks/features/shell/presentation/shortcuts/intents.dart';
import 'package:todo_tasks/features/shell/presentation/shortcuts/physical_shortcut.dart';
import 'package:todo_tasks/features/sync/presentation/sync_status_text.dart';
import 'package:todo_tasks/features/tasks/presentation/task_action.dart';
import 'package:todo_tasks/features/tasks/presentation/task_draft.dart';
import 'package:todo_tasks/features/tasks/presentation/pages/task_list_page.dart';
import 'package:todo_tasks/core/widgets/bidi_text.dart';
import 'package:todo_tasks/core/widgets/empty_state.dart';
import 'package:todo_tasks/core/widgets/key_cap.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/quick_add_field.dart';
import 'package:todo_tasks/features/sync/presentation/widgets/sync_status_chip.dart';
import 'package:todo_tasks/features/shell/presentation/sidebar.dart';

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
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  /// Below this width the window is a phone, not a desktop: the sidebar goes
  /// into a drawer and the header stacks, because the fixed column and the
  /// task list cannot share the width any more.
  static const double compactWidth = 720;

  late final _ShellDialogs _dialogs = _ShellDialogs(this);
  late final _ShellActions _actions = _ShellActions(this, _dialogs);

  bool _startupNoticeShown = false;
  String? _shownError;

  TasksCubit get _repo => context.read<TasksCubit>();
  TaskStore get _store => AppScope.of(context).repository.store;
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
    // The tasks come from the cubit, which emits one state per change; the
    // settings are still a notifier, so both are listened to here.
    return BlocBuilder<TasksCubit, TasksState>(
      builder: (context, _) => ListenableBuilder(
        listenable: scope.settings,
        builder: (context, _) => _buildShell(context),
      ),
    );
  }

  Widget _buildShell(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final cloud = AppScope.of(context).cloud;
    final repo = _repo;
    final settings = _settings;
    final visible = _visibleTasks();
    final groups = _groupsFor(visible);
    final selectedId = _effectiveSelection(visible);
    _scheduleMessages(context);

    Widget sidebarWith({ValueChanged<TaskView>? onSelectView}) => Sidebar(
          view: _view,
          counts: repo.counts,
          locale: settings.locale,
          isDark: Theme.of(context).brightness == Brightness.dark,
          onSelectView: onSelectView ?? _actions.selectView,
          onAddTask: _actions.createTask,
          onOpenSettings: () => unawaited(_dialogs.openSettings()),
          onOpenPalette: () => unawaited(_actions.openPalette()),
          onToggleTheme: () => unawaited(_actions.toggleTheme()),
          onChangeLanguage: (locale) {
            unawaited(settings.setLocale(locale));
          },
          cloud: cloud,
          onSignIn: cloud == null ? null : () => unawaited(_dialogs.openSignIn()),
          onSignOut:
              cloud == null ? null : () => unawaited(_dialogs.confirmSignOut()),
          onSyncNow: cloud == null ? null : () => unawaited(_dialogs.syncNow()),
        );

    Widget content({required bool compact}) => Column(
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
              syncChip: compact ? _compactSyncChip(cloud) : null,
              compact: compact,
              onOpenMenu: compact
                  ? () => _scaffoldKey.currentState?.openDrawer()
                  : null,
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
                showHeaders: !_searching &&
                    _view != TaskView.today &&
                    _view != TaskView.overdue,
                draggable: !compact &&
                    !_searching &&
                    _view == TaskView.upcoming,
                onDropOnDay: !compact && _view == TaskView.upcoming && !_searching
                    ? (day, taskId) => _actions.moveTaskToDay(taskId, day)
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
            if (!compact) _StatusBar(taskCount: visible.length),
          ],
        );

    return Shortcuts(
      shortcuts: _actions.shortcuts(),
      child: Actions(
        actions: _actions.actions(),
        child: Focus(
          autofocus: true,
          focusNode: _pageFocus,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < compactWidth;
              return Scaffold(
                key: _scaffoldKey,
                backgroundColor: colors.background,
                drawer: compact
                    ? Drawer(
                        backgroundColor: colors.surface,
                        child: SafeArea(
                          child: sidebarWith(
                            onSelectView: (view) {
                              _actions.selectView(view);
                              // The drawer is a local history entry: popping
                              // it is what closes it.
                              Navigator.of(context).maybePop();
                            },
                          ),
                        ),
                      )
                    : null,
                body: compact
                    ? SafeArea(child: content(compact: true))
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          sidebarWith(),
                          VerticalDivider(width: 1, color: colors.border),
                          Expanded(child: content(compact: false)),
                        ],
                      ),
              );
            },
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

  /// On a desktop the sidebar is always on screen, so the account row at its
  /// foot always says whether the cloud has this device's tasks. On a phone
  /// that sidebar is a drawer, so the same chip sits beside the search field
  /// in the compact header instead of being two taps away.
  Widget? _compactSyncChip(CloudServices? cloud) {
    if (cloud == null) return null;
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[cloud.session, cloud.sync]),
      builder: (context, _) {
        if (cloud.session.user == null) return const SizedBox.shrink();
        return SyncStatusChip(
          status: cloud.sync.status,
          onTap: () => unawaited(_dialogs.syncNow()),
        );
      },
    );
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
    this.syncChip,
    this.compact = false,
    this.onOpenMenu,
  });

  final String title;
  final String subtitle;
  final TextEditingController searchController;
  final FocusNode searchFocus;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final Widget? trailing;

  /// The compact header's sync indicator, beside the search field.
  final Widget? syncChip;

  /// Phone width: the title row keeps the menu button and the search field
  /// takes the line below it, instead of both competing for 390 pixels.
  final bool compact;
  final VoidCallback? onOpenMenu;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;

    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        BidiText(title, maxLines: 1, style: textTheme.headlineSmall),
        const SizedBox(height: 2),
        Text(
          subtitle,
          style: textTheme.bodySmall?.copyWith(color: colors.textMuted),
        ),
      ],
    );

    final search = TextField(
      controller: searchController,
      focusNode: searchFocus,
      onChanged: onSearchChanged,
      style: textTheme.bodyMedium,
      decoration: InputDecoration(
        hintText: l10n.searchHint,
        prefixIcon: Icon(Icons.search, size: 17, color: colors.textMuted),
        suffixIcon: searchController.text.isEmpty
            ? (compact
                ? null
                : Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      widthFactor: 1,
                      child: KeyCap(label: 'Ctrl+F'),
                    ),
                  ))
            : IconButton(
                onPressed: onClearSearch,
                icon: const Icon(Icons.close_rounded, size: 16),
                color: colors.textMuted,
                tooltip: l10n.clearSearch,
              ),
      ),
    );

    if (compact) {
      return Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(8, 6, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                if (onOpenMenu != null)
                  IconButton(
                    onPressed: onOpenMenu,
                    icon: const Icon(Icons.menu_rounded, size: 22),
                    color: colors.textSecondary,
                    tooltip: l10n.sidebarViews,
                    constraints:
                        const BoxConstraints.tightFor(width: 44, height: 44),
                  ),
                Expanded(child: titleBlock),
                if (trailing != null) ...<Widget>[
                  const SizedBox(width: 8),
                  trailing!,
                ],
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: <Widget>[
                Expanded(child: search),
                if (syncChip != null) ...<Widget>[
                  const SizedBox(width: 6),
                  syncChip!,
                ],
              ],
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(22, 18, 22, 10),
      child: Row(
        children: <Widget>[
          Expanded(child: titleBlock),
          if (trailing != null) ...<Widget>[trailing!, const SizedBox(width: 12)],
          SizedBox(width: 280, child: search),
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
      // The keyboard hints are a desktop extra, and the first thing to go when
      // a narrow window cannot hold them beside the count.
      child: LayoutBuilder(
        builder: (context, constraints) {
          final roomy = constraints.maxWidth >= 620;
          final some = constraints.maxWidth >= 420;
          return Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  l10n.tasksCount(taskCount),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall?.copyWith(color: colors.textMuted),
                ),
              ),
              if (roomy) ...<Widget>[
                hint('Space', l10n.markDone),
                hint('Enter', l10n.edit),
              ],
              if (some) hint('Ctrl+K', l10n.commandPalette),
            ],
          );
        },
      ),
    );
  }
}
