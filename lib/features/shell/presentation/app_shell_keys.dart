part of 'app_shell.dart';

/// The key map and the actions it triggers, kept apart from what each action
/// does.
Map<ShortcutActivator, Intent> _shortcutsFor(_ShellActions a) {
    PhysicalShortcut plain(PhysicalKeyboardKey key) =>
        PhysicalShortcut(key, when: a._notTyping);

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

Map<Type, Action<Intent>> _actionsFor(_ShellActions a) {
    return <Type, Action<Intent>>{
      NewTaskIntent: CallbackAction<NewTaskIntent>(
        onInvoke: (_) {
          unawaited(a.createTask());
          return null;
        },
      ),
      OpenPaletteIntent: CallbackAction<OpenPaletteIntent>(
        onInvoke: (_) {
          unawaited(a.openPalette());
          return null;
        },
      ),
      FocusSearchIntent: CallbackAction<FocusSearchIntent>(
        onInvoke: (_) {
          a._shell._searchFocus.requestFocus();
          return null;
        },
      ),
      UndoIntent: CallbackAction<UndoIntent>(
        onInvoke: (_) {
          unawaited(a.undo());
          return null;
        },
      ),
      SwitchViewIntent: CallbackAction<SwitchViewIntent>(
        onInvoke: (intent) {
          a.selectView(intent.view);
          return null;
        },
      ),
      ToggleDoneIntent: CallbackAction<ToggleDoneIntent>(
        onInvoke: (_) {
          unawaited(a.toggleSelectedDone());
          return null;
        },
      ),
      EditSelectedIntent: CallbackAction<EditSelectedIntent>(
        onInvoke: (_) {
          unawaited(a.editSelected());
          return null;
        },
      ),
      DeleteSelectedIntent: CallbackAction<DeleteSelectedIntent>(
        onInvoke: (_) {
          unawaited(a.deleteSelected());
          return null;
        },
      ),
      MoveSelectionIntent: CallbackAction<MoveSelectionIntent>(
        onInvoke: (intent) {
          a.moveSelection(intent.delta);
          return null;
        },
      ),
      CloseIntent: CallbackAction<CloseIntent>(
        onInvoke: (_) {
          a.close();
          return null;
        },
      ),
      OpenSettingsIntent: CallbackAction<OpenSettingsIntent>(
        onInvoke: (_) {
          unawaited(a._dialogs.openSettings());
          return null;
        },
      ),
      ShowShortcutsIntent: CallbackAction<ShowShortcutsIntent>(
        onInvoke: (_) {
          unawaited(a._dialogs.showShortcuts());
          return null;
        },
      ),
    };
  }
