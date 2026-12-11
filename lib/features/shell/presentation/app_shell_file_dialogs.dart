part of 'app_shell.dart';

/// Files in and out: export, import, backups and their pickers.

Future<void> _actExportTasks(_ShellDialogs a) async {
    final suggested = 'todo-tasks-${_ShellDialogs._stamp(a._shell._clock.now())}.json';
    String? path;
    try {
      path = await AppScope.of(a._context).files.pickSavePath(
            suggestedName: suggested,
          );
    } on Object {
      path = null;
    }
    try {
      final file = path == null
          ? await a._shell._store.exportToDefaultLocation(a._repo.tasks)
          : await a._shell._store.exportTo(path, a._repo.tasks);
      a.toast(a._l10n.exportDone(file.path));
    } on Object catch (error) {
      a.toast(a._l10n.exportFailed('$error'));
    }
  }

Future<void> _actImportTasks(_ShellDialogs a) async {
    String? path;
    try {
      path = await AppScope.of(a._context).files.pickOpenPath();
    } on Object {
      path = null;
    }
    if (path == null) return;

    final List<Task> incoming;
    try {
      incoming = await a._shell._store.importFrom(path);
    } on Object catch (error) {
      a.toast(a._l10n.importFailed('$error'));
      return;
    }
    if (incoming.isEmpty) {
      a.toast(a._l10n.importDone(0));
      return;
    }

    final mode = await a._askImportMode(incoming.length);
    if (mode == null) return;
    final count = await a._repo.importTasks(
      incoming,
      replace: mode == _ImportMode.replace,
    );
    a.toast(a._l10n.importDone(count), onUndo: () => unawaited(a._repo.undo()));
  }

Future<_ImportMode?> _act_askImportMode(_ShellDialogs a, int count) {
    final colors = a._context.colors;
    final textTheme = Theme.of(a._context).textTheme;
    return showDialog<_ImportMode>(
      context: a._context,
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
                  a._l10n.importReplaceTitle,
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                BidiText(
                  a._l10n.importReplaceBody(count),
                  softWrap: true,
                  style: textTheme.bodyMedium
                      ?.copyWith(color: colors.textSecondary),
                ),
                const SizedBox(height: 22),
                Row(
                  children: <Widget>[
                    TextButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      child: Text(a._l10n.cancel),
                    ),
                    const Spacer(),
                    OutlinedButton(
                      onPressed: () =>
                          Navigator.of(dialogContext).pop(_ImportMode.merge),
                      child: Text(a._l10n.importMerge),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: colors.primary,
                        foregroundColor: colors.onPrimary,
                      ),
                      onPressed: () =>
                          Navigator.of(dialogContext).pop(_ImportMode.replace),
                      child: Text(a._l10n.importReplace),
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

Future<void> _actBackupNow(_ShellDialogs a) async {
    await a._repo.backupNow();
    a.toast(a._l10n.backupCreated);
  }

Future<void> _actRestoreBackup(_ShellDialogs a, String path) async {
    try {
      await a._repo.restoreBackup(path);
      a.toast(a._l10n.restoreDone, onUndo: () => unawaited(a._repo.undo()));
    } on Object catch (error) {
      a.toast(a._l10n.importFailed('$error'));
    }
  }
