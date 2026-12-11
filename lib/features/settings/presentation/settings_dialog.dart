import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/features/sync/domain/cloud_config.dart';
import 'package:todo_tasks/features/sync/domain/cloud_services.dart';
import 'package:todo_tasks/core/app_info.dart';
import 'package:todo_tasks/core/date_x.dart';
import 'package:todo_tasks/features/tasks/data/task_store.dart';
import 'package:todo_tasks/core/l10n/l10n.dart';
import 'package:todo_tasks/features/settings/domain/app_settings.dart';
import 'package:todo_tasks/features/settings/presentation/settings_cloud_section.dart';
import 'package:todo_tasks/features/settings/presentation/settings_section.dart';
import 'package:todo_tasks/features/settings/presentation/settings_sections.dart';
import 'package:todo_tasks/core/theme/app_colors.dart';
import 'package:todo_tasks/core/widgets/dialog_frame.dart';

/// Everything that is not a task: language, theme, auto-archive, cloud sync,
/// backups, export and import, and where the data lives.
Future<void> showSettingsDialog(
  BuildContext context, {
  required AppSettings settings,
  required String dataDir,
  required Future<List<BackupInfo>> Function() loadBackups,
  required VoidCallback onBackupNow,
  required VoidCallback onExport,
  required VoidCallback onImport,
  required Future<void> Function(String path) onRestore,
  CloudServices? cloud,
  VoidCallback? onSignIn,
  VoidCallback? onSignOut,
  VoidCallback? onSyncNow,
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
      cloud: cloud,
      onSignIn: onSignIn,
      onSignOut: onSignOut,
      onSyncNow: onSyncNow,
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
    this.cloud,
    this.onSignIn,
    this.onSignOut,
    this.onSyncNow,
  });

  final AppSettings settings;
  final String dataDir;
  final Future<List<BackupInfo>> Function() loadBackups;
  final VoidCallback onBackupNow;
  final VoidCallback onExport;
  final VoidCallback onImport;
  final Future<void> Function(String path) onRestore;
  final CloudServices? cloud;
  final VoidCallback? onSignIn;
  final VoidCallback? onSignOut;
  final VoidCallback? onSyncNow;

  @override
  State<_SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<_SettingsDialog> {
  List<BackupInfo> _backups = const <BackupInfo>[];
  late final TextEditingController _workerUrl =
      TextEditingController(text: widget.settings.workerUrl);
  String? _urlError;
  bool _urlSaved = false;

  @override
  void initState() {
    super.initState();
    unawaited(_refresh());
  }

  @override
  void dispose() {
    _workerUrl.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final backups = await widget.loadBackups();
    if (!mounted) return;
    setState(() => _backups = backups);
  }

  Future<void> _saveWorkerUrl() async {
    final text = _workerUrl.text.trim();
    final l10n = context.l10n;
    if (text.isEmpty) {
      // Empty is a real choice: the app stays local only.
      await widget.settings.setWorkerUrl('');
      if (!mounted) return;
      setState(() {
        _urlError = null;
        _urlSaved = true;
      });
      return;
    }
    if (CloudConfig.tryParse(text) == null) {
      setState(() {
        _urlError = l10n.workerUrlInvalid;
        _urlSaved = false;
      });
      return;
    }
    await widget.settings.setWorkerUrl(text);
    if (!mounted) return;
    setState(() {
      _urlError = null;
      _urlSaved = true;
      _workerUrl.text = widget.settings.workerUrl;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final settings = widget.settings;
    final latest = _backups.isEmpty ? null : _backups.first;

    return DialogFrame(
      title: l10n.settings,
      icon: Icons.settings_outlined,
      maxWidth: 620,
      // Wrapped, not a fixed row: the version and the close button sit at
      // opposite ends when there is room and take a line each when there is
      // not, so the footer never runs off a narrow phone.
      footer: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: <Widget>[
          Text(
            l10n.version(AppInfo.version),
            style: textTheme.labelSmall?.copyWith(color: colors.textMuted),
          ),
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
          SettingsAppearanceSection(settings: settings),
          SettingsArchiveSection(settings: settings),
          if (widget.cloud != null)
            SettingsCloudSection(
              cloud: widget.cloud!,
              workerUrl: _workerUrl,
              urlError: _urlError,
              urlSaved: _urlSaved,
              onUrlChanged: () {
                if (_urlError != null || _urlSaved) {
                  setState(() {
                    _urlError = null;
                    _urlSaved = false;
                  });
                }
              },
              onSaveWorkerUrl: () => unawaited(_saveWorkerUrl()),
              onSignIn: widget.onSignIn,
              onSignOut: widget.onSignOut,
              onSyncNow: widget.onSyncNow,
            ),
          SettingsSection(
            label: l10n.backups,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // The newest backup, in one line: when it was taken and how
                // many tasks it holds. Everything else in the section hangs off
                // this line, so it is the first thing read. "Back up now" sits
                // on the same line instead of taking a button of its own: on a
                // phone the row has no width to spare, and the wrap below means
                // it drops to its own line rather than running off the edge.
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 10,
                  runSpacing: 2,
                  children: <Widget>[
                    Text(
                      latest == null
                          ? l10n.emptyArchived
                          : '${DateNames.fullDate(latest.createdAt, arabic: context.isArabicInterface)}'
                              ' · ${_time(latest.createdAt)} · '
                              '${l10n.tasksCount(latest.taskCount)}',
                      style: textTheme.bodySmall?.copyWith(
                        color: latest == null
                            ? colors.textMuted
                            : colors.textSecondary,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        widget.onBackupNow();
                        unawaited(_refresh());
                      },
                      icon: const Icon(Icons.save_outlined, size: 14),
                      label: Text(l10n.backupNow),
                      style: TextButton.styleFrom(
                        foregroundColor: colors.accent,
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: const Size(0, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                // One primary action: put the newest backup back. Restoring is
                // the only thing here that changes what the app holds, so it is
                // the filled button; the two file actions under it are
                // secondary and leave the app's own data alone.
                FilledButton.icon(
                  onPressed: latest == null
                      ? null
                      : () async {
                          await widget.onRestore(latest.path);
                          await _refresh();
                        },
                  icon: const Icon(Icons.settings_backup_restore, size: 16),
                  label: Text(l10n.restoreBackup),
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.primary,
                    foregroundColor: colors.onPrimary,
                    minimumSize: const Size.fromHeight(40),
                  ),
                ),
                const SizedBox(height: 8),
                // Stacked and full width on a phone, side by side once there is
                // room for two labels, so neither the labels nor the row can be
                // squeezed off the edge.
                LayoutBuilder(
                  builder: (context, constraints) {
                    final exportButton = OutlinedButton.icon(
                      onPressed: widget.onExport,
                      icon: const Icon(Icons.ios_share_outlined, size: 16),
                      label: Text(l10n.exportJson),
                    );
                    final importButton = OutlinedButton.icon(
                      onPressed: widget.onImport,
                      icon: const Icon(Icons.file_download_outlined, size: 16),
                      label: Text(l10n.importJson),
                    );
                    if (constraints.maxWidth < 480) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          exportButton,
                          const SizedBox(height: 8),
                          importButton,
                        ],
                      );
                    }
                    return Row(
                      children: <Widget>[
                        Expanded(child: exportButton),
                        const SizedBox(width: 8),
                        Expanded(child: importButton),
                      ],
                    );
                  },
                ),
                // Older backups keep a restore link of their own, so an earlier
                // state is still reachable without a new primary action.
                for (final backup in _backups.skip(1).take(3))
                  Padding(
                    padding: const EdgeInsetsDirectional.only(top: 4),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final when = Row(
                          children: <Widget>[
                            Icon(Icons.history,
                                size: 14, color: colors.textMuted),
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
                          ],
                        );
                        final restore = TextButton(
                          onPressed: () async {
                            await widget.onRestore(backup.path);
                            await _refresh();
                          },
                          child: Text(l10n.restoreBackup),
                        );
                        // On a phone the date and the restore link cannot share
                        // a line without one of them being pushed past the
                        // edge, so the link gets its own line under the date.
                        if (constraints.maxWidth < 480) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              when,
                              Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: restore,
                              ),
                            ],
                          );
                        }
                        return Row(
                          children: <Widget>[
                            Expanded(child: when),
                            restore,
                          ],
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
          SettingsSection(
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

/// The account, in Settings: who it is, how the last sync went, and the three
/// things that can be done about it.
