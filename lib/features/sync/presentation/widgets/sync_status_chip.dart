import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/features/sync/presentation/sync_controller.dart';
import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/theme/tokens/app_colors.dart';
import 'package:todo_tasks/features/sync/presentation/sync_status_text.dart';
import 'package:todo_tasks/shared/widgets/inputs/bidi_text.dart';
import 'package:todo_tasks/theme/tokens/app_radius.dart';

/// The one place the app says whether the cloud has this computer's tasks.
///
/// Every phase has its own colour and its own words, and a failure carries the
/// reason in its tooltip: a dot that only says "something is wrong" is the kind
/// of silence this indicator exists to avoid.
class SyncStatusChip extends StatelessWidget {
  const SyncStatusChip({super.key, required this.status, this.onTap});

  final SyncStatus status;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final arabic = context.isArabicInterface;

    final (Color foreground, Color background, IconData icon) =
        switch (status.phase) {
      SyncPhase.signedOut => (
          colors.textMuted,
          colors.background,
          Icons.cloud_off_outlined,
        ),
      SyncPhase.idle => status.lastSyncedAt == null
          ? (colors.textSecondary, colors.background, Icons.cloud_queue)
          : (colors.success, colors.successSubtle, Icons.cloud_done_outlined),
      SyncPhase.syncing => (
          colors.info,
          colors.infoSubtle,
          Icons.sync,
        ),
      SyncPhase.offline => (
          colors.warning,
          colors.warningSubtle,
          Icons.wifi_off_rounded,
        ),
      SyncPhase.error => (
          colors.error,
          colors.errorSubtle,
          Icons.error_outline_rounded,
        ),
    };

    final label = syncPhaseLabel(l10n, status);
    final detail = syncStatusDetail(l10n, status, arabic: arabic);
    final pending = status.pendingCount > 0
        ? '\n${l10n.syncPending(status.pendingCount)}'
        : '';

    return Tooltip(
      message: '$detail$pending',
      waitDuration: const Duration(milliseconds: 400),
      child: Material(
        color: background,
        borderRadius: AppRadius.pillRadius,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.pillRadius,
          child: Container(
            padding: const EdgeInsetsDirectional.fromSTEB(8, 4, 9, 4),
            decoration: BoxDecoration(
              borderRadius: AppRadius.pillRadius,
              border: Border.all(color: foreground.withValues(alpha: 0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(icon, size: 12, color: foreground),
                const SizedBox(width: 5),
                Flexible(
                  child: BidiText(
                    label,
                    maxLines: 1,
                    style: Theme.of(context)
                        .textTheme
                        .labelSmall
                        ?.copyWith(color: foreground),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
