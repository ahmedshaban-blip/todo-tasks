import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/constants/app_info.dart';
import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/theme/tokens/app_radius.dart';
import 'package:todo_tasks/theme/extensions/app_theme_extension.dart';

/// The version and the close button at the foot of Settings.
class SettingsFooter extends StatelessWidget {
  const SettingsFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 8,
      children: <Widget>[
        Text(
          l10n.version(AppInfo.version),
          style: textTheme.labelSmall?.copyWith(color: colors.textMuted),
        ),
        // Closing is not the primary action of this sheet: restore and back up
        // are. So it is a quiet outline in the brand ink, and the coral stays on
        // the one action that changes something.
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: colors.accent,
            side: BorderSide(color: colors.border),
            backgroundColor: colors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: AppRadius.controlRadius,
            ),
          ),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.close),
        ),
      ],
    );
  }
}
