part of 'app_shell.dart';

enum _ImportMode { replace, merge }

/// Everything the shell opens or writes: dialogs, file pickers, backups and the
/// toast at the bottom. Kept out of the widget so the shell reads as layout.
class _ShellDialogs {
  _ShellDialogs(this._shell);

  final _AppShellState _shell;

  BuildContext get _context => _shell.context;

  TasksCubit get _repo => _shell._repo;

  AppLocalizations get _l10n => _context.l10n;

  /// How long a notification stays, with its undo still tappable.
  static const Duration toastDuration = Duration(seconds: 4);

  Timer? _toastTimer;

  /// One notification at a time, gone by itself after [toastDuration].
  ///
  /// The timer is ours on purpose: ScaffoldMessenger only starts its own when
  /// it happens to rebuild after the entrance animation, and a rebuild of the
  /// page below it never reaches it, so its snackbar can sit there forever.
  void toast(String message, {VoidCallback? onUndo}) {
    final messenger = ScaffoldMessenger.maybeOf(_context);
    if (messenger == null) return;
    _toastTimer?.cancel();
    // Replace the last message instead of queueing behind it.
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: BidiText(message, maxLines: 3, softWrap: true),
        duration: toastDuration,
        action: onUndo == null
            ? null
            : SnackBarAction(label: _l10n.undo, onPressed: onUndo),
      ),
    );
    _toastTimer = Timer(toastDuration, () {
      if (messenger.mounted) {
        messenger.hideCurrentSnackBar(reason: SnackBarClosedReason.timeout);
      }
    });
  }

  void dispose() {
    _toastTimer?.cancel();
    _toastTimer = null;
  }

  Future<TaskDraft?> openEditor({Task? task, DateTime? scheduledDay}) {
    return showTaskEditor(
      _context,
      today: _repo.today,
      task: task,
      initialScheduledDay: scheduledDay,
    );
  }

  Future<void> openSettings() {
    final scope = AppScope.of(_context);
    return showSettingsDialog(
      _context,
      settings: _shell._settings,
      dataDir: _shell._store.dataDir.path,
      loadBackups: loadBackups,
      onBackupNow: () => unawaited(backupNow()),
      onExport: () => unawaited(exportTasks()),
      onImport: () => unawaited(importTasks()),
      onRestore: restoreBackup,
      cloud: scope.cloud,
      onSignIn: () => unawaited(openSignIn()),
      onSignOut: () => unawaited(confirmSignOut()),
      onSyncNow: () => unawaited(syncNow()),
    );
  }

  /// The sign-in screen, as a full window rather than a dialog: it is the one
  /// place where the app asks for a password, and it deserves the room.
  Future<void> openSignIn() async {
    final cloud = AppScope.of(_context).cloud;
    if (cloud == null) return;
    final signedIn = await Navigator.of(_context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => SignInPage(
          cloud: cloud,
          settings: _shell._settings,
        ),
      ),
    );
    if (signedIn == true && cloud.session.user != null) {
      toast(_l10n.signInSucceeded(cloud.session.user!.email));
    }
  }

  /// Says what signing out does before doing it, then does exactly that.
  Future<void> confirmSignOut() async {
    final cloud = AppScope.of(_context).cloud;
    if (cloud == null) return;
    final email = cloud.session.user?.email ?? '';
    final confirmed = await showConfirmDialog(
      _context,
      title: _l10n.signOutTitle,
      body: _l10n.signOutBody(email),
      confirmLabel: _l10n.signOutConfirm,
      destructive: true,
    );
    if (!confirmed) return;
    await cloud.sync.signOut();
    toast(_l10n.signedOut);
  }

  /// A sync the person asked for always answers, in words.
  Future<void> syncNow() async {
    final cloud = AppScope.of(_context).cloud;
    if (cloud == null) return;
    if (!cloud.session.isSignedIn) {
      toast(_l10n.syncSignedOut);
      return;
    }
    final arabic = _context.isArabicInterface;
    await cloud.sync.syncNow();
    final status = cloud.sync.status;
    if (status.hasProblem) {
      toast(syncStatusDetail(_l10n, status, arabic: arabic));
      return;
    }
    final conflicts = status.conflicts;
    toast(conflicts > 0 ? _l10n.syncConflicts(conflicts) : _l10n.syncSynced);
  }

  Future<void> showShortcuts() => showShortcutsDialog(_context);

  Future<bool> confirmDelete(Task task) {
    return showConfirmDialog(
      _context,
      title: _l10n.confirmDeleteTitle,
      body: _l10n.confirmDeleteBody(task.title),
      confirmLabel: _l10n.delete,
      destructive: true,
    );
  }

  Future<bool> confirmArchiveAll(int count) {
    return showConfirmDialog(
      _context,
      title: _l10n.confirmArchiveAllTitle(count),
      body: _l10n.confirmArchiveAllBody,
      confirmLabel: _l10n.archive,
    );
  }

  Future<List<BackupInfo>> loadBackups() => _shell._store.listBackups();

  Future<void> backupNow() async {
    await _repo.backupNow();
    toast(_l10n.backupCreated);
  }

  Future<void> restoreBackup(String path) async {
    try {
      await _repo.restoreBackup(path);
      toast(_l10n.restoreDone, onUndo: () => unawaited(_repo.undo()));
    } on Object catch (error) {
      toast(_l10n.importFailed('$error'));
    }
  }

  Future<void> exportTasks() async {
    final suggested = 'todo-tasks-${_stamp(_shell._clock.now())}.json';
    String? path;
    try {
      path = await AppScope.of(_context).files.pickSavePath(
            suggestedName: suggested,
          );
    } on Object {
      path = null;
    }
    try {
      final file = path == null
          ? await _shell._store.exportToDefaultLocation(_repo.tasks)
          : await _shell._store.exportTo(path, _repo.tasks);
      toast(_l10n.exportDone(file.path));
    } on Object catch (error) {
      toast(_l10n.exportFailed('$error'));
    }
  }

  Future<void> importTasks() async {
    String? path;
    try {
      path = await AppScope.of(_context).files.pickOpenPath();
    } on Object {
      path = null;
    }
    if (path == null) return;

    final List<Task> incoming;
    try {
      incoming = await _shell._store.importFrom(path);
    } on Object catch (error) {
      toast(_l10n.importFailed('$error'));
      return;
    }
    if (incoming.isEmpty) {
      toast(_l10n.importDone(0));
      return;
    }

    final mode = await _askImportMode(incoming.length);
    if (mode == null) return;
    final count = await _repo.importTasks(
      incoming,
      replace: mode == _ImportMode.replace,
    );
    toast(_l10n.importDone(count), onUndo: () => unawaited(_repo.undo()));
  }

  Future<_ImportMode?> _askImportMode(int count) {
    final colors = _context.colors;
    final textTheme = Theme.of(_context).textTheme;
    return showDialog<_ImportMode>(
      context: _context,
      builder: (dialogContext) => Dialog(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: colors.border),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                BidiText(
                  _l10n.importReplaceTitle,
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                BidiText(
                  _l10n.importReplaceBody(count),
                  softWrap: true,
                  style: textTheme.bodyMedium
                      ?.copyWith(color: colors.textSecondary),
                ),
                const SizedBox(height: 22),
                Row(
                  children: <Widget>[
                    TextButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      child: Text(_l10n.cancel),
                    ),
                    const Spacer(),
                    OutlinedButton(
                      onPressed: () =>
                          Navigator.of(dialogContext).pop(_ImportMode.merge),
                      child: Text(_l10n.importMerge),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: colors.primary,
                        foregroundColor: colors.onPrimary,
                      ),
                      onPressed: () =>
                          Navigator.of(dialogContext).pop(_ImportMode.replace),
                      child: Text(_l10n.importReplace),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<PaletteCommand> paletteCommands() {
    final l10n = _l10n;
    return <PaletteCommand>[
      PaletteCommand(
        id: 'new',
        label: l10n.cmdNewTask,
        icon: Icons.add_rounded,
        shortcut: 'Ctrl+N',
      ),
      PaletteCommand(
        id: 'today',
        label: l10n.cmdGoToday,
        icon: Icons.wb_sunny_outlined,
        shortcut: 'Ctrl+1',
      ),
      PaletteCommand(
        id: 'upcoming',
        label: l10n.cmdGoUpcoming,
        icon: Icons.calendar_month_outlined,
        shortcut: 'Ctrl+2',
      ),
      PaletteCommand(
        id: 'completed',
        label: l10n.cmdGoCompleted,
        icon: Icons.check_circle_outline,
        shortcut: 'Ctrl+3',
      ),
      PaletteCommand(
        id: 'overdue',
        label: l10n.cmdGoOverdue,
        icon: Icons.error_outline_rounded,
        shortcut: 'Ctrl+4',
      ),
      PaletteCommand(
        id: 'archived',
        label: l10n.cmdGoArchived,
        icon: Icons.inventory_2_outlined,
        shortcut: 'Ctrl+5',
      ),
      PaletteCommand(
        id: 'archive-completed',
        label: l10n.cmdArchiveAllCompleted,
        icon: Icons.archive_outlined,
      ),
      PaletteCommand(
        id: 'move-overdue',
        label: l10n.cmdMoveOverdue,
        icon: Icons.move_to_inbox_outlined,
      ),
      PaletteCommand(
        id: 'theme',
        label: l10n.cmdToggleTheme,
        icon: Icons.contrast_rounded,
      ),
      PaletteCommand(
        id: 'language',
        label: l10n.cmdSwitchLanguage,
        icon: Icons.language,
      ),
      PaletteCommand(
        id: 'export',
        label: l10n.cmdExport,
        icon: Icons.ios_share_outlined,
      ),
      PaletteCommand(
        id: 'import',
        label: l10n.cmdImport,
        icon: Icons.file_download_outlined,
      ),
      PaletteCommand(
        id: 'backup',
        label: l10n.cmdBackupNow,
        icon: Icons.save_outlined,
      ),
      PaletteCommand(
        id: 'settings',
        label: l10n.cmdSettings,
        icon: Icons.settings_outlined,
        shortcut: 'Ctrl+,',
      ),
      PaletteCommand(
        id: 'shortcuts',
        label: l10n.cmdShortcuts,
        icon: Icons.keyboard_outlined,
        shortcut: 'Ctrl+/',
      ),
    ];
  }

  static String _stamp(DateTime value) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${value.year}-${two(value.month)}-${two(value.day)}';
  }
}
