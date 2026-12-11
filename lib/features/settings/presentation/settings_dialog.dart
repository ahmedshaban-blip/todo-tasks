import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/features/sync/domain/cloud_config.dart';
import 'package:todo_tasks/features/sync/domain/cloud_services.dart';
import 'package:todo_tasks/core/app_info.dart';
import 'package:todo_tasks/core/date_x.dart';
import 'package:todo_tasks/features/tasks/data/task_store.dart';
import 'package:todo_tasks/core/l10n/l10n.dart';
import 'package:todo_tasks/features/settings/domain/app_settings.dart';
import 'package:todo_tasks/core/theme/app_colors.dart';
import 'package:todo_tasks/features/sync/presentation/sync_status_text.dart';
import 'package:todo_tasks/core/widgets/bidi_text.dart';
import 'package:todo_tasks/features/sync/presentation/widgets/sync_status_chip.dart';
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
          if (widget.cloud != null)
            _Section(
              label: l10n.cloudSection,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: TextField(
                          controller: _workerUrl,
                          textDirection: TextDirection.ltr,
                          textAlign: TextAlign.left,
                          onChanged: (_) {
                            if (_urlError != null || _urlSaved) {
                              setState(() {
                                _urlError = null;
                                _urlSaved = false;
                              });
                            }
                          },
                          onSubmitted: (_) => unawaited(_saveWorkerUrl()),
                          style: textTheme.bodySmall,
                          decoration: InputDecoration(
                            hintText: l10n.workerUrlHint,
                            isDense: true,
                            errorText: _urlError,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: colors.primary,
                          foregroundColor: colors.onPrimary,
                        ),
                        onPressed: () => unawaited(_saveWorkerUrl()),
                        child: Text(l10n.saveWorkerUrl),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  BidiText(
                    l10n.workerUrlHelp,
                    softWrap: true,
                    style: textTheme.bodySmall
                        ?.copyWith(color: colors.textMuted),
                  ),
                  if (_urlSaved) ...<Widget>[
                    const SizedBox(height: 6),
                    Row(
                      children: <Widget>[
                        Icon(Icons.check_circle_outline,
                            size: 14, color: colors.success),
                        const SizedBox(width: 6),
                        Expanded(
                          child: BidiText(
                            l10n.workerUrlSaved,
                            style: textTheme.labelSmall
                                ?.copyWith(color: colors.success),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 14),
                  _AccountPanel(
                    cloud: widget.cloud!,
                    onSignIn: widget.onSignIn,
                    onSignOut: widget.onSignOut,
                    onSyncNow: widget.onSyncNow,
                  ),
                ],
              ),
            ),
          _Section(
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

/// The account, in Settings: who it is, how the last sync went, and the three
/// things that can be done about it.
class _AccountPanel extends StatelessWidget {
  const _AccountPanel({
    required this.cloud,
    this.onSignIn,
    this.onSignOut,
    this.onSyncNow,
  });

  final CloudServices cloud;
  final VoidCallback? onSignIn;
  final VoidCallback? onSignOut;
  final VoidCallback? onSyncNow;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[cloud.session, cloud.sync]),
      builder: (context, _) {
        final user = cloud.session.user;
        if (user == null) {
          return Row(
            children: <Widget>[
              Icon(Icons.cloud_off_outlined, size: 15, color: colors.textMuted),
              const SizedBox(width: 8),
              Expanded(
                child: BidiText(
                  l10n.syncSignedOut,
                  style: textTheme.bodySmall
                      ?.copyWith(color: colors.textSecondary),
                ),
              ),
              OutlinedButton.icon(
                onPressed: onSignIn,
                icon: const Icon(Icons.login_rounded, size: 16),
                label: Text(l10n.signIn),
              ),
            ],
          );
        }

        final status = cloud.sync.status;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(Icons.account_circle_outlined,
                    size: 15, color: colors.textMuted),
                const SizedBox(width: 8),
                Expanded(
                  child: BidiText(
                    user.email,
                    maxLines: 1,
                    style: textTheme.bodySmall
                        ?.copyWith(color: colors.textSecondary),
                  ),
                ),
                const SizedBox(width: 8),
                SyncStatusChip(status: status, onTap: onSyncNow),
              ],
            ),
            const SizedBox(height: 6),
            BidiText(
              syncStatusDetail(l10n, status, arabic: context.isArabicInterface),
              softWrap: true,
              style: textTheme.labelSmall?.copyWith(color: colors.textMuted),
            ),
            if (cloud.session.storageError != null) ...<Widget>[
              const SizedBox(height: 6),
              BidiText(
                l10n.syncStorageUnavailable,
                softWrap: true,
                style: textTheme.labelSmall?.copyWith(color: colors.warning),
              ),
            ],
            const SizedBox(height: 10),
            // Wrapped, not a fixed row: two labels with icons do not fit side
            // by side on a narrow phone in either direction.
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                OutlinedButton.icon(
                  onPressed: status.isBusy ? null : onSyncNow,
                  icon: const Icon(Icons.sync, size: 16),
                  label: Text(l10n.syncNow),
                ),
                OutlinedButton.icon(
                  onPressed: onSignOut,
                  icon: const Icon(Icons.logout_rounded, size: 16),
                  label: Text(l10n.signOut),
                ),
              ],
            ),
          ],
        );
      },
    );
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
