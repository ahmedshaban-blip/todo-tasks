part of 'app_shell.dart';

/// What the shell does to the view: pick it, move in it, close it, restyle it.
void _actSelectView(_ShellActions a, TaskView view) {
    a._shell._mutate(() {
      a._shell._view = view;
      a._shell._query = '';
      a._shell._selectedId = null;
      a._shell._searchController.clear();
    });
    a._shell._pageFocus.requestFocus();
  }

void _actMoveSelection(_ShellActions a, int delta) {
    final visible = _visibleTasks(a._shell);
    if (visible.isEmpty) return;
    final current = _effectiveSelection(a._shell, visible);
    var index = visible.indexWhere((task) => task.id == current);
    if (index < 0) index = 0;
    final next = (index + delta).clamp(0, visible.length - 1);
    final id = visible[next].id;
    a._shell._mutate(() => a._shell._selectedId = id);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      a._shell._listKey.currentState?.scrollToTask(id);
    });
  }

void _actClose(_ShellActions a) {
    if (a._shell._searching) {
      a._shell._mutate(() {
        a._shell._query = '';
        a._shell._searchController.clear();
      });
      return;
    }
    a._shell._pageFocus.requestFocus();
  }

Future<void> _actUndo(_ShellActions a) async {
    if (!a._repo.canUndo) {
      a._dialogs.toast(a._l10n.nothingToUndo);
      return;
    }
    await a._repo.undo();
    a._dialogs.toast(a._l10n.undoDone);
  }

Future<void> _actToggleTheme(_ShellActions a) async {
    final dark = Theme.of(a._context).brightness == Brightness.dark;
    await a._settings
        .setThemeMode(dark ? AppThemeMode.light : AppThemeMode.dark);
  }

Future<void> _actOpenPalette(_ShellActions a) async {
    final id = await AppRouter.commandPalette(
      a._context,
      commands: a._dialogs.paletteCommands(),
    );
    if (id != null) await a.runCommand(id);
  }

Future<void> _actRunCommand(_ShellActions a, String id) async {
    switch (id) {
      case 'new':
        await a.createTask();
      case 'today':
        a.selectView(TaskView.today);
      case 'upcoming':
        a.selectView(TaskView.upcoming);
      case 'completed':
        a.selectView(TaskView.completed);
      case 'overdue':
        a.selectView(TaskView.overdue);
      case 'archived':
        a.selectView(TaskView.archived);
      case 'archive-completed':
        await a.archiveAllCompleted();
      case 'move-overdue':
        await a.moveAllOverdueToToday();
      case 'theme':
        await a.toggleTheme();
      case 'language':
        await a._settings.setLanguage(
          a._settings.resolveLanguageCode(
                    systemLanguageCode: WidgetsBinding
                        .instance.platformDispatcher.locale.languageCode,
                  ) ==
                  'ar'
              ? AppLanguage.english
              : AppLanguage.arabic,
        );
      case 'export':
        await a._dialogs.exportTasks();
      case 'import':
        await a._dialogs.importTasks();
      case 'backup':
        await a._dialogs.backupNow();
      case 'settings':
        await a._dialogs.openSettings();
      case 'shortcuts':
        await a._dialogs.showShortcuts();
    }
  }
