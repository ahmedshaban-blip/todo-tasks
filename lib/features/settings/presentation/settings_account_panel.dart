import 'package:material_ui/material_ui.dart';
import 'package:todo_tasks/features/sync/domain/cloud_services.dart';
import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/theme/tokens/app_colors.dart';
import 'package:todo_tasks/features/sync/presentation/sync_status_text.dart';
import 'package:todo_tasks/shared/widgets/inputs/bidi_text.dart';
import 'package:todo_tasks/features/sync/presentation/widgets/sync_status_chip.dart';

class SettingsAccountPanel extends StatelessWidget {
  const SettingsAccountPanel({super.key, 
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
