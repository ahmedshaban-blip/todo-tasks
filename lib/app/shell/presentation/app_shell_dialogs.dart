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
          gateway: cloud.auth,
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

  Future<void> backupNow() => _actBackupNow(this);

  Future<void> restoreBackup(String path) => _actRestoreBackup(this, path);

  Future<void> exportTasks() => _actExportTasks(this);

  Future<void> importTasks() => _actImportTasks(this);

  Future<_ImportMode?> _askImportMode(int count) => _actAskImportMode(this, count);

  List<PaletteCommand> paletteCommands() => _actPaletteCommands(this);

  static String _stamp(DateTime value) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${value.year}-${two(value.month)}-${two(value.day)}';
  }
}
