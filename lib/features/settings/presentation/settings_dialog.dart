import 'package:flutter_bloc/flutter_bloc.dart';

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/features/sync/domain/cloud_config.dart';
import 'package:todo_tasks/features/sync/domain/cloud_services.dart';
import 'package:todo_tasks/features/tasks/data/datasources/task_store.dart';
import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/features/settings/domain/app_settings.dart';
import 'package:todo_tasks/features/settings/presentation/settings_backup_section.dart';
import 'package:todo_tasks/features/settings/presentation/settings_cloud_section.dart';
import 'package:todo_tasks/features/settings/presentation/settings_data_folder_section.dart';
import 'package:todo_tasks/features/settings/presentation/settings_footer.dart';
import 'package:todo_tasks/features/settings/presentation/settings_appearance_section.dart';
import 'package:todo_tasks/shared/widgets/layouts/dialog_frame.dart';
import 'package:todo_tasks/features/settings/presentation/settings_archive_section.dart';
import 'package:todo_tasks/features/settings/presentation/cubit/settings_dialog_cubit.dart';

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
  late final TextEditingController _workerUrl = TextEditingController(
    text: widget.settings.workerUrl,
  );
  late final SettingsDialogCubit _cubit = SettingsDialogCubit();

  @override
  void initState() {
    super.initState();
    unawaited(_refresh());
  }

  @override
  void dispose() {
    _cubit.close();
    _workerUrl.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final backups = await widget.loadBackups();
    if (!mounted) return;
    _cubit.backupsLoaded(backups);
  }

  Future<void> _saveWorkerUrl() async {
    final text = _workerUrl.text.trim();
    final l10n = context.l10n;
    if (text.isEmpty) {
      // Empty is a real choice: the app stays local only.
      await widget.settings.setWorkerUrl('');
      if (!mounted) return;
      _cubit.urlAccepted();
      return;
    }
    if (CloudConfig.tryParse(text) == null) {
      _cubit.urlRejected(l10n.workerUrlInvalid);
      return;
    }
    await widget.settings.setWorkerUrl(text);
    if (!mounted) return;
    _cubit.urlAccepted();
    _workerUrl.text = widget.settings.workerUrl;
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SettingsDialogCubit>.value(
      value: _cubit,
      child: BlocBuilder<SettingsDialogCubit, SettingsDialogState>(
        builder: (context, dialogState) {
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
                    urlError: dialogState.urlError,
                    urlSaved: dialogState.urlSaved,
                    onUrlChanged: () {
                      if (dialogState.urlError != null ||
                          dialogState.urlSaved) {
                        _cubit.urlCleared();
                      }
                    },
                    onSaveWorkerUrl: () => unawaited(_saveWorkerUrl()),
                    onSignIn: widget.onSignIn,
                    onSignOut: widget.onSignOut,
                    onSyncNow: widget.onSyncNow,
                  ),
                SettingsBackupSection(
                  backups: dialogState.backups,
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
        },
      ),
    );
  }
}

/// The account, in Settings: who it is, how the last sync went, and the three
/// things that can be done about it.
