part of 'app_shell.dart';

/// The behaviour behind the keys, the row menu and the sidebar. It sits in the
/// same library as the shell so it can act on the shell's state directly, and it
/// keeps the widget file about layout.
class _ShellActions {
  _ShellActions(this._shell, this._dialogs);

  final _AppShellState _shell;
  final _ShellDialogs _dialogs;

  BuildContext get _context => _shell.context;
  TasksCubit get _repo => _shell._repo;
  AppSettings get _settings => _shell._settings;
  AppLocalizations get _l10n => _context.l10n;

  /// True while a text field has the keyboard, so plain letters and arrows keep
  /// working as typing instead of firing shortcuts.
  Map<ShortcutActivator, Intent> shortcuts() => _shortcutsFor(this);

  Map<Type, Action<Intent>> actions() => _actionsFor(this);

  Future<void> createTask() => _actCreateTask(this);

  Future<void> openEditor(Task task) => _actOpenEditor(this, task);

  Future<void> editSelected() => _actEditSelected(this);

  Future<void> toggleSelectedDone() => _actToggleSelectedDone(this);

  Future<void> deleteSelected() => _actDeleteSelected(this);

  Future<void> quickAdd(QuickAddResult result) => _actQuickAdd(this, result);

  void toggleDone(Task task) => _actToggleDone(this, task);

  Future<void> handleAction(Task task, TaskAction action) => _actHandleAction(this, task, action);

  Future<void> moveTaskToDay(String taskId, DateTime day) => _actMoveTaskToDay(this, taskId, day);

  Future<void> moveAllOverdueToToday() => _actMoveAllOverdueToToday(this);

  Future<void> archiveAllCompleted() => _actArchiveAllCompleted(this);

  void selectView(TaskView view) => _actSelectView(this, view);

  void moveSelection(int delta) => _actMoveSelection(this, delta);

  void close() => _actClose(this);

  Future<void> undo() => _actUndo(this);

  Future<void> toggleTheme() => _actToggleTheme(this);

  Future<void> openPalette() => _actOpenPalette(this);

  Future<void> runCommand(String id) => _actRunCommand(this, id);

  bool get _typing {
    final focus = FocusManager.instance.primaryFocus;
    final target = focus?.context;
    if (target == null) return false;
    if (target.widget is EditableText) return true;
    return target.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  bool _notTyping() => !_typing;









  Task? _selectedTask() {
    final visible = _visibleTasks(_shell);
    final id = _effectiveSelection(_shell, visible);
    if (id == null) return null;
    for (final task in visible) {
      if (task.id == id) return task;
    }
    return null;
  }







  DateTime? _defaultScheduledDay() => switch (_shell._view) {
        TaskView.today => _repo.today,
        TaskView.upcoming => DateX.addDays(_repo.today, 1),
        _ => null,
      };













  /// Runs a change and shows its notification at once.
  ///
  /// The repository changes its list and tells the page before it writes to
  /// disk, so the notification does not wait for the drive: on a slow or busy
  /// disk that would delay the undo affordance that goes with it.
  void _change(Future<void> Function() change, String message) {
    unawaited(change());
    _dialogs.toast(message, onUndo: () => unawaited(_repo.undo()));
  }



  void _setStatus(Task task, TaskStatus status, String message) {
    _change(() => _repo.setStatus(task.id, status), message);
  }

  void _moveTo(Task task, DateTime day, String message) {
    _change(() => _repo.moveToDay(task.id, day), message);
  }

  Future<void> _pickDate(Task task) async {
    final picked = await showDatePicker(
      context: _context,
      initialDate: task.scheduledDate ?? _repo.today,
      firstDate: DateX.addDays(_repo.today, -3650),
      lastDate: DateX.addDays(_repo.today, 3650),
      helpText: _l10n.scheduledDay,
    );
    if (picked == null) return;
    _moveTo(task, picked, _l10n.saved);
  }

  Future<void> _delete(Task task) async {
    final confirmed = await _dialogs.confirmDelete(task);
    if (!confirmed) return;
    await _repo.delete(task.id);
    _dialogs.toast(_l10n.taskDeleted, onUndo: () => unawaited(_repo.undo()));
  }












}
