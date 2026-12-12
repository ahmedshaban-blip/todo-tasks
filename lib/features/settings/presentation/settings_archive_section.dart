import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/theme/tokens/app_colors.dart';
import 'package:todo_tasks/shared/widgets/inputs/bidi_text.dart';
import 'package:todo_tasks/features/settings/domain/app_settings.dart';
import 'package:todo_tasks/features/settings/presentation/settings_section.dart';

/// The interface language and the theme.
class SettingsArchiveSection extends StatelessWidget {
  const SettingsArchiveSection({super.key, required this.settings});

  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final days = settings.autoArchiveDays;
    final enabled = settings.autoArchiveEnabled;
    return SettingsSection(
      label: l10n.autoArchive,
      child: Row(
        children: <Widget>[
          Switch(
            value: enabled,
            onChanged: (value) => unawaited(settings.setAutoArchive(enabled: value)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: BidiText(
              l10n.autoArchiveHint(days),
              softWrap: true,
              style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
            ),
          ),
          IconButton(
            onPressed: days > 1
                ? () => unawaited(settings.setAutoArchive(
                      enabled: enabled,
                      days: days - 1,
                    ))
                : null,
            icon: const Icon(Icons.remove_circle_outline, size: 18),
            color: colors.textSecondary,
          ),
          IconButton(
            onPressed: () => unawaited(settings.setAutoArchive(
                  enabled: enabled,
                  days: days + 1,
                )),
            icon: const Icon(Icons.add_circle_outline, size: 18),
            color: colors.textSecondary,
          ),
        ],
      ),
    );
  }
}
