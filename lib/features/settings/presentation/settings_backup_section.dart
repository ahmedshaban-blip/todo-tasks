import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/date_x.dart';
import 'package:todo_tasks/core/l10n/l10n.dart';
import 'package:todo_tasks/core/theme/app_colors.dart';
import 'package:todo_tasks/features/settings/presentation/settings_section.dart';
import 'package:todo_tasks/features/tasks/data/task_store_models.dart';


/// The backups: the newest one, a restore for it and the three before it, and
/// the two file actions that leave the app's own data alone.
class SettingsBackupSection extends StatelessWidget {
  const SettingsBackupSection({
    super.key,
    required this.backups,
    required this.onBackupNow,
    required this.onRestore,
    required this.onExport,
    required this.onImport,
    required this.onChanged,
  });

  final List<BackupInfo> backups;
  final VoidCallback onBackupNow;
  final Future<void> Function(String path) onRestore;
  final VoidCallback onExport;
  final VoidCallback onImport;
  final Future<void> Function() onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final latest = backups.isEmpty ? null : backups.first;
    return SettingsSection(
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
              onBackupNow();
              unawaited(onChanged());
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
                await onRestore(latest.path);
                await onChanged();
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
            onPressed: onExport,
            icon: const Icon(Icons.ios_share_outlined, size: 16),
            label: Text(l10n.exportJson),
          );
          final importButton = OutlinedButton.icon(
            onPressed: onImport,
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
      for (final backup in backups.skip(1).take(3))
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
                  await onRestore(backup.path);
                  await onChanged();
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
);
  }

  String _time(DateTime value) {
    final hour = value.hour.toString().padLeft(2, '0');
    final minute = value.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}
