import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../cloud/cloud_config.dart';
import '../../cloud/cloud_services.dart';
import '../../core/app_info.dart';
import '../../core/date_x.dart';
import '../../data/task_store.dart';
import '../../l10n/l10n.dart';
import '../../state/app_settings.dart';
import '../../theme/app_colors.dart';
import '../sync_status_text.dart';
import '../widgets/bidi_text.dart';
import '../widgets/sync_status_chip.dart';
import 'dialog_frame.dart';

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
            Row(
              children: <Widget>[
                OutlinedButton.icon(
                  onPressed: status.isBusy ? null : onSyncNow,
                  icon: const Icon(Icons.sync, size: 16),
                  label: Text(l10n.syncNow),
                ),
                const SizedBox(width: 8),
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
