import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/app_info.dart';
import '../../core/date_x.dart';
import '../../data/task_store.dart';
import '../../l10n/l10n.dart';
import '../../state/app_settings.dart';
import '../../theme/app_colors.dart';
import '../widgets/bidi_text.dart';
import 'dialog_frame.dart';

/// Everything that is not a task: language, theme, auto-archive, backups,
/// export and import, and where the data lives.
Future<void> showSettingsDialog(
  BuildContext context, {
  required AppSettings settings,
  required String dataDir,
  required Future<List<BackupInfo>> Function() loadBackups,
  required VoidCallback onBackupNow,
  required VoidCallback onExport,
  required VoidCallback onImport,
  required Future<void> Function(String path) onRestore,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) => _SettingsDialog(
      settings: settings,
      dataDir: dataDir,
      loadBackups: loadBackups,
      onBackupNow: onBackupNow,
      onExport: onExport,
      onImport: onImport,
      onRestore: onRestore,
    ),
  );
}

class _SettingsDialog extends StatefulWidget {
  const _SettingsDialog({
    required this.settings,
    required this.dataDir,
    required this.loadBackups,
    required this.onBackupNow,
    required this.onExport,
    required this.onImport,
    required this.onRestore,
  });

  final AppSettings settings;
  final String dataDir;
  final Future<List<BackupInfo>> Function() loadBackups;
  final VoidCallback onBackupNow;
  final VoidCallback onExport;
  final VoidCallback onImport;
  final Future<void> Function(String path) onRestore;

  @override
  State<_SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<_SettingsDialog> {
  List<BackupInfo> _backups = const <BackupInfo>[];

  @override
  void initState() {
    super.initState();
    unawaited(_refresh());
  }

  Future<void> _refresh() async {
    final backups = await widget.loadBackups();
    if (!mounted) return;
    setState(() => _backups = backups);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final settings = widget.settings;

    Widget choice(String label, bool selected, VoidCallback onTap) {
      return ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        showCheckmark: false,
        labelStyle: textTheme.labelMedium?.copyWith(
          color: selected ? colors.onPrimary : colors.textSecondary,
        ),
        selectedColor: colors.primary,
        backgroundColor: colors.background,
        side: BorderSide(color: selected ? colors.primary : colors.border),
      );
    }

    return DialogFrame(
      title: l10n.settings,
      icon: Icons.settings_outlined,
      maxWidth: 620,
      footer: Row(
        children: <Widget>[
          Text(
            l10n.version(AppInfo.version),
            style: textTheme.labelSmall?.copyWith(color: colors.textMuted),
          ),
          const Spacer(),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colors.primary,
              foregroundColor: colors.onPrimary,
            ),
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.close),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _Section(
            label: l10n.language,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                choice(l10n.themeSystem, settings.locale == null,
                    () => unawaited(settings.setLocale(null))),
                choice('English', settings.locale?.languageCode == 'en',
                    () => unawaited(settings.setLocale(AppSettings.english))),
                choice('العربية', settings.locale?.languageCode == 'ar',
                    () => unawaited(settings.setLocale(AppSettings.arabic))),
              ],
            ),
          ),
          _Section(
            label: l10n.theme,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                choice(l10n.themeLight, settings.themeMode == ThemeMode.light,
                    () => unawaited(settings.setThemeMode(ThemeMode.light))),
                choice(l10n.themeDark, settings.themeMode == ThemeMode.dark,
                    () => unawaited(settings.setThemeMode(ThemeMode.dark))),
                choice(l10n.themeSystem, settings.themeMode == ThemeMode.system,
                    () => unawaited(settings.setThemeMode(ThemeMode.system))),
              ],
            ),
          ),
          _Section(
            label: l10n.autoArchive,
            child: Row(
              children: <Widget>[
                Switch(
                  value: settings.autoArchiveEnabled,
                  onChanged: (value) => unawaited(
                    settings.setAutoArchive(enabled: value),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: BidiText(
                    l10n.autoArchiveHint(settings.autoArchiveDays),
                    softWrap: true,
                    style: textTheme.bodySmall
                        ?.copyWith(color: colors.textSecondary),
                  ),
                ),
                IconButton(
                  onPressed: settings.autoArchiveDays > 1
                      ? () => unawaited(settings.setAutoArchive(
                            enabled: settings.autoArchiveEnabled,
                            days: settings.autoArchiveDays - 1,
                          ))
                      : null,
                  icon: const Icon(Icons.remove_circle_outline, size: 18),
                  color: colors.textSecondary,
                ),
                IconButton(
                  onPressed: () => unawaited(settings.setAutoArchive(
                        enabled: settings.autoArchiveEnabled,
                        days: settings.autoArchiveDays + 1,
                      )),
                  icon: const Icon(Icons.add_circle_outline, size: 18),
                  color: colors.textSecondary,
                ),
              ],
            ),
          ),
          _Section(
            label: l10n.backups,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    OutlinedButton.icon(
                      onPressed: () {
                        widget.onBackupNow();
                        unawaited(_refresh());
                      },
                      icon: const Icon(Icons.save_outlined, size: 16),
                      label: Text(l10n.backupNow),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: widget.onExport,
                      icon: const Icon(Icons.ios_share_outlined, size: 16),
                      label: Text(l10n.exportJson),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: widget.onImport,
                      icon: const Icon(Icons.file_download_outlined, size: 16),
                      label: Text(l10n.importJson),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (_backups.isEmpty)
                  Text(
                    l10n.emptyArchived,
                    style: textTheme.bodySmall
                        ?.copyWith(color: colors.textMuted),
                  ),
                for (final backup in _backups.take(4))
                  Padding(
                    padding: const EdgeInsetsDirectional.only(bottom: 4),
                    child: Row(
                      children: <Widget>[
                        Icon(Icons.history, size: 14, color: colors.textMuted),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${DateNames.fullDate(backup.createdAt, arabic: context.isArabicInterface)}'
                            ' · ${_time(backup.createdAt)} · '
                            '${l10n.tasksCount(backup.taskCount)}',
                            style: textTheme.bodySmall
                                ?.copyWith(color: colors.textSecondary),
                          ),
                        ),
                        TextButton(
                          onPressed: () async {
                            await widget.onRestore(backup.path);
                            await _refresh();
                          },
                          child: Text(l10n.restoreBackup),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          _Section(
            label: l10n.dataFolder(widget.dataDir),
            child: SelectableText(
              widget.dataDir,
              style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  String _time(DateTime value) {
    final hour = value.hour.toString().padLeft(2, '0');
    final minute = value.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          BidiText(
            label,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: colors.textMuted, letterSpacing: 0.4),
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}
