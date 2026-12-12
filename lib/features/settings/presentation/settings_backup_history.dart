import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/utils/date_x.dart';
import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/features/tasks/domain/entities/backup_info.dart';
import 'package:todo_tasks/theme/extensions/app_theme_extension.dart';

/// The three backups before the newest one, each with its own restore link.
class SettingsBackupHistory extends StatelessWidget {
  const SettingsBackupHistory({
    super.key,
    required this.backups,
    required this.onRestore,
    required this.onChanged,
  });

  final List<BackupInfo> backups;
  final Future<void> Function(String path) onRestore;
  final Future<void> Function() onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // Older backups keep a restore link of their own, so an earlier
        // state is still reachable without a new primary action.
        for (final backup in backups.skip(1).take(3))
          Padding(
            padding: const EdgeInsetsDirectional.only(top: 4),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final when = Row(
                  children: <Widget>[
                    Icon(Icons.history, size: 14, color: colors.textMuted),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${DateNames.fullDate(backup.createdAt, arabic: context.isArabicInterface)}'
                        ' · ${_time(backup.createdAt)} · '
                        '${l10n.tasksCount(backup.taskCount)}',
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.textSecondary,
                        ),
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
    );
  }

  String _time(DateTime value) {
    final hour = value.hour.toString().padLeft(2, '0');
    final minute = value.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}
