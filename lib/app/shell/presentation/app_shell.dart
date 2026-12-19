import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/services/clock.dart';
import 'package:todo_tasks/core/utils/date_x.dart';
import 'package:todo_tasks/app/di/cloud_services.dart';
import 'package:todo_tasks/features/tasks/domain/quick_add_parser.dart';
import 'package:todo_tasks/features/tasks/domain/usecases/quick_add_task.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/domain/task_queries.dart';
import 'package:todo_tasks/features/tasks/presentation/cubit/tasks_cubit.dart';
import 'package:todo_tasks/features/tasks/presentation/cubit/tasks_cubit_edits.dart';
import 'package:todo_tasks/features/tasks/presentation/cubit/tasks_state.dart';
import 'package:todo_tasks/features/tasks/data/datasources/task_store.dart';
import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/app/di/app_scope.dart';
import 'package:todo_tasks/app/router/app_router.dart';
import 'package:todo_tasks/features/settings/domain/app_settings.dart';
import 'package:todo_tasks/features/settings/presentation/app_settings_flutter.dart';
import 'package:todo_tasks/features/auth/presentation/sign_in_page.dart';
import 'package:todo_tasks/features/tasks/presentation/date_labels.dart';
import 'package:todo_tasks/app/shell/presentation/command_palette.dart';
import 'package:todo_tasks/shared/widgets/feedback/confirm_dialog.dart';
import 'package:todo_tasks/app/shell/presentation/shortcuts/intents.dart';
import 'package:todo_tasks/app/shell/presentation/shortcuts/physical_shortcut.dart';
import 'package:todo_tasks/features/sync/presentation/sync_status_text.dart';
import 'package:todo_tasks/features/tasks/presentation/task_action.dart';
import 'package:todo_tasks/features/tasks/presentation/task_draft.dart';
import 'package:todo_tasks/features/tasks/presentation/screens/task_list_page.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/editor/smart_date_picker.dart';
import 'package:todo_tasks/shared/widgets/inputs/bidi_text.dart';
import 'package:todo_tasks/shared/widgets/feedback/empty_state.dart';
import 'package:todo_tasks/shared/widgets/inputs/key_cap.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/quick_add_field.dart';
import 'package:todo_tasks/features/sync/presentation/widgets/sync_status_chip.dart';
import 'package:todo_tasks/app/shell/presentation/sidebar.dart';
import 'package:todo_tasks/app/shell/presentation/drawer_swipe_area.dart';
import 'package:todo_tasks/features/share/domain/repositories/share_intake.dart';
import 'package:todo_tasks/features/share/data/trim_shared_text.dart';
import 'package:todo_tasks/app/shell/presentation/cubit/shell_cubit.dart';
import 'package:todo_tasks/theme/tokens/app_sizes.dart';
import 'package:todo_tasks/theme/extensions/app_theme_extension.dart';

part 'app_shell_parts.dart';

part 'app_shell_actions.dart';
part 'app_shell_dialogs.dart';
part 'app_shell_header.dart';
part 'app_shell_status_bar.dart';
part 'app_shell_content.dart';
part 'app_shell_sidebar.dart';
part 'app_shell_keys.dart';
part 'app_shell_task_actions.dart';
part 'app_shell_view_actions.dart';
part 'app_shell_file_dialogs.dart';
part 'app_shell_palette.dart';
part 'app_shell_reminders.dart';
part 'app_shell_intake.dart';

/// The window: sidebar, header, quick add, list and status bar, plus every
/// keyboard action that acts on the current view.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late final ShellCubit _cubit = ShellCubit();

  TaskView get _view => _cubit.state.view;

  set _view(TaskView value) => _cubit.setView(value);

  String get _query => _cubit.state.query;

  set _query(String value) => _cubit.setQuery(value);

  String? get _selectedId => _cubit.state.selectedId;

  set _selectedId(String? value) => _cubit.select(value);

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
  static const double compactWidth = AppSizes.compactBreakpoint;

  late final _ShellDialogs _dialogs = _ShellDialogs(this);
  late final _ShellActions _actions = _ShellActions(this, _dialogs);

  bool _startupNoticeShown = false;
  String? _shownError;
  bool _remindersWired = false;
  StreamSubscription<String>? _reminderOpens;
  bool _intakeWired = false;
  StreamSubscription<ShareRequest>? _intakeSub;

  /// A share waiting to be handed to the quick add field, once.
  String? _sharedDraft;

  TasksCubit get _repo => context.read<TasksCubit>();
  TaskStore get _store => AppScope.of(context).repository.store;
  AppSettings get _settings => AppScope.of(context).settings;
  Clock get _clock => AppScope.of(context).clock;

  bool get _searching => _query.trim().isNotEmpty;

  /// Lets the behaviour class change shell state through the cubit.
  void _mutate(VoidCallback action) => action();

  /// Hands a shared draft to the quick add field, once.
  void setSharedDraft(String? text) {
    if (!mounted) return;
    setState(() => _sharedDraft = text);
  }

  void _clearSearch() {
    _cubit.clearSearch();
    _searchController.clear();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    wireReminders();
    wireIntake();
  }

  @override
  void dispose() {
    unawaited(_reminderOpens?.cancel());
    unawaited(_intakeSub?.cancel());
    _cubit.close();
    _dialogs.dispose();
    _pageFocus.dispose();
    _searchFocus.dispose();
    _quickAddFocus.dispose();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    // The tasks come from the cubit, which emits one state per change; the
    // settings are still a notifier, so both are listened to here.
    return BlocProvider<ShellCubit>.value(
      value: _cubit,
      child: BlocBuilder<TasksCubit, TasksState>(
        builder: (context, _) => BlocBuilder<ShellCubit, ShellState>(
          builder: (context, _) => ListenableBuilder(
            listenable: scope.settingsChanges,
            builder: (context, _) => _buildShell(context),
          ),
        ),
      ),
    );
  }

  Widget _buildShell(BuildContext context) {
    final colors = context.colors;
    final cloud = AppScope.of(context).cloud;
    _scheduleMessages(context);
    // The draft is handed over on this frame; the field keeps it from there.
    if (_sharedDraft != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setSharedDraft(null);
      });
    }

    Widget sidebarWith({ValueChanged<TaskView>? onSelectView}) =>
        _ShellSidebar(shell: this, cloud: cloud, onSelectView: onSelectView);

    Widget content({required bool compact}) => _ShellContent(
      shell: this,
      compact: compact,
      onSearchChanged: (value) => _query = value,
      onClearSearch: _clearSearch,
      onSelect: (task) {
        _selectedId = task.id;
        _pageFocus.requestFocus();
      },
      onToggleDone: (task) {
        _selectedId = task.id;
        _actions.toggleDone(task);
      },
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
                floatingActionButton: compact
                    ? FloatingActionButton(
                        onPressed: () => unawaited(_actions.createTask()),
                        backgroundColor: colors.primary,
                        foregroundColor: colors.onPrimary,
                        tooltip: context.l10n.addTask,
                        child: const Icon(Icons.add_rounded),
                      )
                    : null,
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
                    // A phone opens the drawer with a swipe on empty space as
                    // well as with the menu button. A wide window has the
                    // sidebar on screen, so there is nothing to swipe open.
                    ? SafeArea(
                        child: DrawerSwipeArea(
                          onOpen: () => _scaffoldKey.currentState?.openDrawer(),
                          child: content(compact: true),
                        ),
                      )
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
