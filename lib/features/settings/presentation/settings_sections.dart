import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/l10n/l10n.dart';
import 'package:todo_tasks/core/theme/app_colors.dart';
import 'package:todo_tasks/core/widgets/bidi_text.dart';
import 'package:todo_tasks/features/settings/domain/app_settings.dart';
import 'package:todo_tasks/features/settings/presentation/settings_choice.dart';
import 'package:todo_tasks/features/settings/presentation/settings_section.dart';

/// The interface language and the theme.
class SettingsAppearanceSection extends StatelessWidget {
  const SettingsAppearanceSection({super.key, required this.settings});

  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final themeMode = settings.themeMode;
    final locale = settings.locale;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SettingsSection(
          label: l10n.language,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              SettingsChoice(
                label: l10n.themeSystem,
                selected: locale == null,
                onTap: () => unawaited(settings.setLocale(null)),
              ),
              SettingsChoice(
                label: 'English',
                selected: locale?.languageCode == 'en',
                onTap: () => unawaited(settings.setLocale(AppSettings.english)),
              ),
              SettingsChoice(
                label: 'العربية',
                selected: locale?.languageCode == 'ar',
                onTap: () => unawaited(settings.setLocale(AppSettings.arabic)),
              ),
            ],
          ),
        ),
        SettingsSection(
          label: l10n.theme,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              SettingsChoice(
                label: l10n.themeLight,
                selected: themeMode == ThemeMode.light,
                onTap: () => unawaited(settings.setThemeMode(ThemeMode.light)),
              ),
              SettingsChoice(
                label: l10n.themeDark,
                selected: themeMode == ThemeMode.dark,
                onTap: () => unawaited(settings.setThemeMode(ThemeMode.dark)),
              ),
              SettingsChoice(
                label: l10n.themeSystem,
                selected: themeMode == ThemeMode.system,
                onTap: () => unawaited(settings.setThemeMode(ThemeMode.system)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The auto-archive rule: on or off, and how many days.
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
