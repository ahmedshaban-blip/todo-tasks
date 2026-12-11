import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/features/sync/domain/cloud_config.dart';
import 'package:todo_tasks/features/sync/domain/cloud_services.dart';
import 'package:todo_tasks/features/tasks/data/task_store.dart';
import 'package:todo_tasks/core/l10n/l10n.dart';
import 'package:todo_tasks/features/settings/domain/app_settings.dart';
import 'package:todo_tasks/features/settings/presentation/settings_backup_section.dart';
import 'package:todo_tasks/features/settings/presentation/settings_cloud_section.dart';
import 'package:todo_tasks/features/settings/presentation/settings_data_folder_section.dart';
import 'package:todo_tasks/features/settings/presentation/settings_footer.dart';
import 'package:todo_tasks/features/settings/presentation/settings_appearance_section.dart';
import 'package:todo_tasks/core/widgets/dialog_frame.dart';
import 'package:todo_tasks/features/settings/presentation/settings_archive_section.dart';

part 'settings_dialog_widget.dart';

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
    final l10n = context.l10n;
    final settings = widget.settings;

    return DialogFrame(
      title: l10n.settings,
      icon: Icons.settings_outlined,
      maxWidth: 620,
      // Wrapped, not a fixed row: the version and the close button sit at
      // opposite ends when there is room and take a line each when there is
      // not, so the footer never runs off a narrow phone.
      footer: const SettingsFooter(),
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
          SettingsBackupSection(
            backups: _backups,
            onBackupNow: widget.onBackupNow,
            onRestore: widget.onRestore,
            onExport: widget.onExport,
            onImport: widget.onImport,
            onChanged: _refresh,
          ),
          SettingsDataFolderSection(dataDir: widget.dataDir),
        ],
      ),
    );
  }

}

/// The account, in Settings: who it is, how the last sync went, and the three
/// things that can be done about it.
