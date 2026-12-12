import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/features/settings/presentation/settings_choice.dart';
import 'package:todo_tasks/features/settings/presentation/settings_section.dart';
import 'package:todo_tasks/features/settings/domain/app_settings.dart';

/// The interface language and the theme.
class SettingsAppearanceSection extends StatelessWidget {
  const SettingsAppearanceSection({super.key, required this.settings});

  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final themeMode = settings.themeMode;
    final language = settings.language;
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
                selected: language == AppLanguage.system,
                onTap: () =>
                    unawaited(settings.setLanguage(AppLanguage.system)),
              ),
              SettingsChoice(
                label: 'English',
                selected: language == AppLanguage.english,
                onTap: () =>
                    unawaited(settings.setLanguage(AppLanguage.english)),
              ),
              SettingsChoice(
                label: 'العربية',
                selected: language == AppLanguage.arabic,
                onTap: () =>
                    unawaited(settings.setLanguage(AppLanguage.arabic)),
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
                selected: themeMode == AppThemeMode.light,
                onTap: () =>
                    unawaited(settings.setThemeMode(AppThemeMode.light)),
              ),
              SettingsChoice(
                label: l10n.themeDark,
                selected: themeMode == AppThemeMode.dark,
                onTap: () =>
                    unawaited(settings.setThemeMode(AppThemeMode.dark)),
              ),
              SettingsChoice(
                label: l10n.themeSystem,
                selected: themeMode == AppThemeMode.system,
                onTap: () =>
                    unawaited(settings.setThemeMode(AppThemeMode.system)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The auto-archive rule: on or off, and how many days.
