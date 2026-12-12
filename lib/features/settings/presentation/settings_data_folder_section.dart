import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/theme/tokens/app_colors.dart';
import 'package:todo_tasks/features/settings/presentation/settings_section.dart';

/// Where the tasks live, shown so it can be copied out.
class SettingsDataFolderSection extends StatelessWidget {
  const SettingsDataFolderSection({super.key, required this.dataDir});

  final String dataDir;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    return SettingsSection(
      label: l10n.dataFolder(dataDir),
      child: SelectableText(
        dataDir,
        style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
      ),
    );
  }
}
