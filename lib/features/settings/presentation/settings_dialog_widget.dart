part of 'settings_dialog.dart';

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
