part of 'app_shell.dart';

/// The behaviour behind the keys, the row menu and the sidebar. It sits in the
/// same library as the shell so it can act on the shell's state directly, and it
/// keeps the widget file about layout.
class _ShellActions {
  _ShellActions(this._shell, this._dialogs);

  final _AppShellState _shell;
  final _ShellDialogs _dialogs;

  BuildContext get _context => _shell.context;
  TaskRepository get _repo => _shell._repo;
  AppSettings get _settings => _shell._settings;
  AppLocalizations get _l10n => _context.l10n;

  /// True while a text field has the keyboard, so plain letters and arrows keep
  /// working as typing instead of firing shortcuts.
  bool get _typing {
    final focus = FocusManager.instance.primaryFocus;
    final target = focus?.context;
    if (target == null) return false;
    if (target.widget is EditableText) return true;
    return target.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  bool _notTyping() => !_typing;

  Map<ShortcutActivator, Intent> shortcuts() {
    PhysicalShortcut plain(PhysicalKeyboardKey key) =>
        PhysicalShortcut(key, when: _notTyping);

    return <ShortcutActivator, Intent>{
      // Commands that carry a modifier work everywhere, even while typing.
      const PhysicalShortcut(PhysicalKeyboardKey.keyN, control: true):
          const NewTaskIntent(),
      const PhysicalShortcut(PhysicalKeyboardKey.keyK, control: true):
          const OpenPaletteIntent(),
      const PhysicalShortcut(PhysicalKeyboardKey.keyP, control: true):
          const OpenPaletteIntent(),
      const PhysicalShortcut(PhysicalKeyboardKey.keyF, control: true):
          const FocusSearchIntent(),
      const PhysicalShortcut(PhysicalKeyboardKey.keyZ, control: true):
          const UndoIntent(),
      const PhysicalShortcut(PhysicalKeyboardKey.comma, control: true):
          const OpenSettingsIntent(),
      const PhysicalShortcut(PhysicalKeyboardKey.slash, control: true):
          const ShowShortcutsIntent(),
      const PhysicalShortcut(PhysicalKeyboardKey.digit1, control: true):
          const SwitchViewIntent(TaskView.today),
      const PhysicalShortcut(PhysicalKeyboardKey.digit2, control: true):
          const SwitchViewIntent(TaskView.upcoming),
      const PhysicalShortcut(PhysicalKeyboardKey.digit3, control: true):
          const SwitchViewIntent(TaskView.completed),
      const PhysicalShortcut(PhysicalKeyboardKey.digit4, control: true):
          const SwitchViewIntent(TaskView.overdue),
      const PhysicalShortcut(PhysicalKeyboardKey.digit5, control: true):
          const SwitchViewIntent(TaskView.archived),

      // Single keys, only when nothing is being typed.
      plain(PhysicalKeyboardKey.keyN): const NewTaskIntent(),
      plain(PhysicalKeyboardKey.enter): const EditSelectedIntent(),
      plain(PhysicalKeyboardKey.space): const ToggleDoneIntent(),
      plain(PhysicalKeyboardKey.keyX): const ToggleDoneIntent(),
      plain(PhysicalKeyboardKey.delete): const DeleteSelectedIntent(),
      plain(PhysicalKeyboardKey.backspace): const DeleteSelectedIntent(),
      plain(PhysicalKeyboardKey.arrowDown): const MoveSelectionIntent(1),
      plain(PhysicalKeyboardKey.arrowUp): const MoveSelectionIntent(-1),
      plain(PhysicalKeyboardKey.keyJ): const MoveSelectionIntent(1),
      plain(PhysicalKeyboardKey.keyK): const MoveSelectionIntent(-1),
      plain(PhysicalKeyboardKey.escape): const CloseIntent(),
      plain(PhysicalKeyboardKey.digit1): const SwitchViewIntent(TaskView.today),
      plain(PhysicalKeyboardKey.digit2):
          const SwitchViewIntent(TaskView.upcoming),
      plain(PhysicalKeyboardKey.digit3):
          const SwitchViewIntent(TaskView.completed),
      plain(PhysicalKeyboardKey.digit4):
          const SwitchViewIntent(TaskView.overdue),
      plain(PhysicalKeyboardKey.digit5):
          const SwitchViewIntent(TaskView.archived),
    };
  }

  Map<Type, Action<Intent>> actions() {
    return <Type, Action<Intent>>{
      NewTaskIntent: CallbackAction<NewTaskIntent>(
        onInvoke: (_) {
          unawaited(createTask());
          return null;
        },
      ),
      OpenPaletteIntent: CallbackAction<OpenPaletteIntent>(
        onInvoke: (_) {
          unawaited(openPalette());
          return null;
        },
      ),
      FocusSearchIntent: CallbackAction<FocusSearchIntent>(
        onInvoke: (_) {
          _shell._searchFocus.requestFocus();
          return null;
        },
      ),
      UndoIntent: CallbackAction<UndoIntent>(
        onInvoke: (_) {
          unawaited(undo());
          return null;
        },
      ),
      SwitchViewIntent: CallbackAction<SwitchViewIntent>(
        onInvoke: (intent) {
          selectView(intent.view);
          return null;
        },
      ),
      ToggleDoneIntent: CallbackAction<ToggleDoneIntent>(
        onInvoke: (_) {
          unawaited(toggleSelectedDone());
          return null;
        },
      ),
      EditSelectedIntent: CallbackAction<EditSelectedIntent>(
        onInvoke: (_) {
          unawaited(editSelected());
          return null;
        },
      ),
      DeleteSelectedIntent: CallbackAction<DeleteSelectedIntent>(
        onInvoke: (_) {
          unawaited(deleteSelected());
          return null;
        },
      ),
      MoveSelectionIntent: CallbackAction<MoveSelectionIntent>(
        onInvoke: (intent) {
          moveSelection(intent.delta);
          return null;
        },
      ),
      CloseIntent: CallbackAction<CloseIntent>(
        onInvoke: (_) {
          close();
          return null;
        },
      ),
      OpenSettingsIntent: CallbackAction<OpenSettingsIntent>(
        onInvoke: (_) {
          unawaited(_dialogs.openSettings());
          return null;
        },
      ),
      ShowShortcutsIntent: CallbackAction<ShowShortcutsIntent>(
        onInvoke: (_) {
          unawaited(_dialogs.showShortcuts());
          return null;
        },
      ),
    };
  }

  void selectView(TaskView view) {
    _shell._mutate(() {
      _shell._view = view;
      _shell._query = '';
      _shell._selectedId = null;
      _shell._searchController.clear();
    });
    _shell._pageFocus.requestFocus();
  }

  void moveSelection(int delta) {
    final visible = _shell._visibleTasks();
    if (visible.isEmpty) return;
    final current = _shell._effectiveSelection(visible);
    var index = visible.indexWhere((task) => task.id == current);
    if (index < 0) index = 0;
    final next = (index + delta).clamp(0, visible.length - 1);
    final id = visible[next].id;
    _shell._mutate(() => _shell._selectedId = id);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _shell._listKey.currentState?.scrollToTask(id);
    });
  }

  Task? _selectedTask() {
    final visible = _shell._visibleTasks();
    final id = _shell._effectiveSelection(visible);
    if (id == null) return null;
    for (final task in visible) {
      if (task.id == id) return task;
    }
    return null;
  }

  void close() {
    if (_shell._searching) {
      _shell._mutate(() {
        _shell._query = '';
        _shell._searchController.clear();
      });
      return;
    }
    _shell._pageFocus.requestFocus();
  }

  Future<void> undo() async {
    if (!_repo.canUndo) {
      _dialogs.toast(_l10n.nothingToUndo);
      return;
    }
    await _repo.undo();
    _dialogs.toast(_l10n.undoDone);
  }

  Future<void> createTask() async {
    final draft = await _dialogs.openEditor(scheduledDay: _defaultScheduledDay());
    if (draft == null) return;
    final task = await _repo.add(
      title: draft.title,
      notes: draft.notes,
      scheduledDate: draft.scheduledDate,
      dueDate: draft.dueDate,
      status: draft.status,
      priority: draft.priority,
      tags: draft.tags,
      checklist: draft.checklist,
    );
    _shell._mutate(() => _shell._selectedId = task.id);
    _dialogs.toast(_l10n.taskAdded, onUndo: () => unawaited(_repo.undo()));
  }

  DateTime? _defaultScheduledDay() => switch (_shell._view) {
        TaskView.today => _repo.today,
        TaskView.upcoming => DateX.addDays(_repo.today, 1),
        _ => null,
      };

  Future<void> openEditor(Task task) async {
    final draft = await _dialogs.openEditor(task: task);
    if (draft == null) return;
    await _repo.update(
      task.copyWith(
        title: draft.title,
        notes: draft.notes,
        scheduledDate: draft.scheduledDate,
        clearScheduledDate: draft.scheduledDate == null,
        dueDate: draft.dueDate,
        clearDueDate: draft.dueDate == null,
        status: draft.status,
        priority: draft.priority,
        tags: draft.tags,
        checklist: draft.checklist,
      ),
    );
    _dialogs.toast(_l10n.saved, onUndo: () => unawaited(_repo.undo()));
  }

  Future<void> editSelected() async {
    final task = _selectedTask();
    if (task == null) return;
    await openEditor(task);
  }

  Future<void> toggleSelectedDone() async {
    final task = _selectedTask();
    if (task == null) return;
    toggleDone(task);
  }

  Future<void> deleteSelected() async {
    final task = _selectedTask();
    if (task == null) return;
    await _delete(task);
  }

  Future<void> quickAdd(QuickAddResult result) async {
    final task = await _repo.add(
      title: result.title,
      scheduledDate: result.scheduledDate ?? _defaultScheduledDay(),
      dueDate: result.dueDate,
      priority: result.priority,
      tags: result.tags,
    );
    _shell._mutate(() => _shell._selectedId = task.id);
    _dialogs.toast(_l10n.taskAdded, onUndo: () => unawaited(_repo.undo()));
  }

  void toggleDone(Task task) {
    final wasFinished = task.isFinished;
    _change(
      () => _repo.toggleDone(task.id),
      wasFinished ? _l10n.statusNotStarted : _l10n.statusDone,
    );
  }

  /// Runs a change and shows its notification at once.
  ///
  /// The repository changes its list and tells the page before it writes to
  /// disk, so the notification does not wait for the drive: on a slow or busy
  /// disk that would delay the undo affordance that goes with it.
  void _change(Future<void> Function() change, String message) {
    unawaited(change());
    _dialogs.toast(message, onUndo: () => unawaited(_repo.undo()));
  }

  Future<void> handleAction(Task task, TaskAction action) async {
    switch (action) {
      case TaskAction.edit:
        await openEditor(task);
      case TaskAction.startProgress:
        _setStatus(task, TaskStatus.inProgress, _l10n.statusInProgress);
      case TaskAction.markDone:
        _setStatus(task, TaskStatus.done, _l10n.statusDone);
      case TaskAction.markCancelled:
        _setStatus(task, TaskStatus.cancelled, _l10n.statusCancelled);
      case TaskAction.markNotStarted:
        _setStatus(task, TaskStatus.notStarted, _l10n.statusNotStarted);
      case TaskAction.moveToToday:
        _moveTo(task, _repo.today, _l10n.movedToToday);
      case TaskAction.moveToTomorrow:
        _moveTo(task, DateX.addDays(_repo.today, 1), _l10n.movedToTomorrow);
      case TaskAction.pickDate:
        await _pickDate(task);
      case TaskAction.archive:
        _change(() => _repo.archive(task.id), _l10n.taskArchived);
      case TaskAction.unarchive:
        _change(() => _repo.unarchive(task.id), _l10n.taskRestored);
      case TaskAction.delete:
        await _delete(task);
    }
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

  Future<void> moveTaskToDay(String taskId, DateTime day) async {
    await _repo.moveToDay(taskId, day);
    _dialogs.toast(_l10n.saved, onUndo: () => unawaited(_repo.undo()));
  }

  Future<void> moveAllOverdueToToday() async {
    final moved = await _repo.moveAllOverdueToToday();
    if (moved == 0) return;
    _dialogs.toast(_l10n.tasksMoved, onUndo: () => unawaited(_repo.undo()));
  }

  Future<void> archiveAllCompleted() async {
    final count = _repo.counts.completed;
    if (count == 0) return;
    final confirmed = await _dialogs.confirmArchiveAll(count);
    if (!confirmed) return;
    final archived = await _repo.archiveCompleted();
    _dialogs.toast(
      _l10n.archivedCount(archived),
      onUndo: () => unawaited(_repo.undo()),
    );
  }

  Future<void> toggleTheme() async {
    await _settings.toggleBrightness(Theme.of(_context).brightness);
  }

  Future<void> openPalette() async {
    final id = await showCommandPalette(
      _context,
      commands: _dialogs.paletteCommands(),
    );
    if (id != null) await runCommand(id);
  }

  Future<void> runCommand(String id) async {
    switch (id) {
      case 'new':
        await createTask();
      case 'today':
        selectView(TaskView.today);
      case 'upcoming':
        selectView(TaskView.upcoming);
      case 'completed':
        selectView(TaskView.completed);
      case 'overdue':
        selectView(TaskView.overdue);
      case 'archived':
        selectView(TaskView.archived);
      case 'archive-completed':
        await archiveAllCompleted();
      case 'move-overdue':
        await moveAllOverdueToToday();
      case 'theme':
        await toggleTheme();
      case 'language':
        await _settings.setLocale(
          _settings.resolveLocale().languageCode == 'ar'
              ? AppSettings.english
              : AppSettings.arabic,
        );
      case 'export':
        await _dialogs.exportTasks();
      case 'import':
        await _dialogs.importTasks();
      case 'backup':
        await _dialogs.backupNow();
      case 'settings':
        await _dialogs.openSettings();
      case 'shortcuts':
        await _dialogs.showShortcuts();
    }
  }
}
