import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/features/shell/presentation/sidebar_icon_action.dart';

import 'package:todo_tasks/features/sync/domain/cloud_services.dart';
import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/theme/tokens/app_colors.dart';
import 'package:todo_tasks/shared/widgets/inputs/bidi_text.dart';
import 'package:todo_tasks/features/sync/presentation/widgets/sync_status_chip.dart';

class SidebarAccount extends StatelessWidget {
  const SidebarAccount({
    super.key,
    required this.cloud,
    required this.onSignIn,
    required this.onSignOut,
    required this.onSyncNow,
  });

  final CloudServices cloud;
  final VoidCallback onSignIn;
  final VoidCallback onSignOut;
  final VoidCallback onSyncNow;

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
          return Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(14, 6, 14, 8),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onSignIn,
                icon: const Icon(Icons.cloud_outlined, size: 16),
                label: Text(
                  l10n.signIn,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          );
        }
        final status = cloud.sync.status;
        return Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 6, 10, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 2, end: 4),
                child: Row(
                  children: <Widget>[
                    Icon(
                      Icons.account_circle_outlined,
                      size: 14,
                      color: colors.textMuted,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: BidiText(
                        user.email,
                        maxLines: 1,
                        style: textTheme.labelSmall
                            ?.copyWith(color: colors.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: <Widget>[
                  Flexible(
                    child: SyncStatusChip(status: status, onTap: onSyncNow),
                  ),
                  const SizedBox(width: 4),
                  SidebarIconAction(
                    icon: Icons.sync,
                    tooltip: l10n.syncNow,
                    onPressed: status.isBusy ? null : onSyncNow,
                  ),
                  SidebarIconAction(
                    icon: Icons.logout_rounded,
                    tooltip: l10n.signOut,
                    onPressed: onSignOut,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
