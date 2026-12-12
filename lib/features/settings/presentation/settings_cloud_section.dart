import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/shared/widgets/inputs/bidi_text.dart';
import 'package:todo_tasks/features/settings/presentation/settings_account_panel.dart';
import 'package:todo_tasks/features/settings/presentation/settings_section.dart';
import 'package:todo_tasks/app/di/cloud_services.dart';
import 'package:todo_tasks/theme/extensions/app_theme_extension.dart';

/// The worker address and the account: the half of Settings that needs a
/// network.
class SettingsCloudSection extends StatelessWidget {
  const SettingsCloudSection({
    super.key,
    required this.cloud,
    required this.workerUrl,
    required this.urlError,
    required this.urlSaved,
    required this.onUrlChanged,
    required this.onSaveWorkerUrl,
    this.onSignIn,
    this.onSignOut,
    this.onSyncNow,
  });

  final CloudServices cloud;
  final TextEditingController workerUrl;
  final String? urlError;
  final bool urlSaved;
  final VoidCallback onUrlChanged;
  final VoidCallback onSaveWorkerUrl;
  final VoidCallback? onSignIn;
  final VoidCallback? onSignOut;
  final VoidCallback? onSyncNow;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    return SettingsSection(
      label: l10n.cloudSection,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: workerUrl,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.left,
                  onChanged: (_) => onUrlChanged(),
                  onSubmitted: (_) => onSaveWorkerUrl(),
                  style: textTheme.bodySmall,
                  decoration: InputDecoration(
                    hintText: l10n.workerUrlHint,
                    isDense: true,
                    errorText: urlError,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: colors.primary,
                  foregroundColor: colors.onPrimary,
                ),
                onPressed: () => onSaveWorkerUrl(),
                child: Text(l10n.saveWorkerUrl),
              ),
            ],
          ),
          const SizedBox(height: 6),
          BidiText(
            l10n.workerUrlHelp,
            softWrap: true,
            style: textTheme.bodySmall?.copyWith(color: colors.textMuted),
          ),
          if (urlSaved) ...<Widget>[
            const SizedBox(height: 6),
            Row(
              children: <Widget>[
                Icon(
                  Icons.check_circle_outline,
                  size: 14,
                  color: colors.success,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: BidiText(
                    l10n.workerUrlSaved,
                    style: textTheme.labelSmall?.copyWith(
                      color: colors.success,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          SettingsAccountPanel(
            cloud: cloud,
            onSignIn: onSignIn,
            onSignOut: onSignOut,
            onSyncNow: onSyncNow,
          ),
        ],
      ),
    );
  }
}
