import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/constants/app_info.dart';
import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/shared/widgets/inputs/bidi_text.dart';
import 'package:todo_tasks/theme/tokens/app_radius.dart';
import 'package:todo_tasks/theme/extensions/app_theme_extension.dart';

/// The app's name and its one line, at the top of the sidebar.
class SidebarHeader extends StatelessWidget {
  const SidebarHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(18, 20, 18, 16),
      child: Row(
        children: <Widget>[
          ClipRRect(
            borderRadius: AppRadius.smallRadius,
            child: Image.asset(
              'assets/icon/app_icon.png',
              width: 30,
              height: 30,
              filterQuality: FilterQuality.medium,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  AppInfo.name,
                  style: textTheme.titleMedium?.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                BidiText(
                  l10n.appTagline,
                  maxLines: 1,
                  style: textTheme.labelSmall?.copyWith(
                    color: colors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
