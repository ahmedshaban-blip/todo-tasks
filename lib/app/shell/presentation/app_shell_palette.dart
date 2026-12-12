part of 'app_shell.dart';

/// The command palette list: every command the shell offers, by name.

List<PaletteCommand> _actPaletteCommands(_ShellDialogs a) {
    final l10n = a._l10n;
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
