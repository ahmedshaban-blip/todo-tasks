import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/features/settings/domain/app_settings.dart';

/// The domain's language and theme choices, in the framework's own types.
///
/// The settings model is pure Dart; only the widget tree knows about `Locale`
/// and `ThemeMode`, and this is the one place the two meet.
extension AppSettingsFlutter on AppSettings {
  /// The chosen language, or null when the app should follow the system.
  Locale? get chosenLocale => switch (language) {
        AppLanguage.arabic => const Locale('ar'),
        AppLanguage.english => const Locale('en'),
        AppLanguage.system => null,
      };

  ThemeMode get materialThemeMode => switch (themeMode) {
        AppThemeMode.light => ThemeMode.light,
        AppThemeMode.dark => ThemeMode.dark,
        AppThemeMode.system => ThemeMode.system,
      };

  /// The language actually shown, after the system fallback.
  Locale resolveLocale([Locale? systemLocale]) {
    final code = resolveLanguageCode(
      systemLanguageCode: systemLocale?.languageCode ??
          WidgetsBinding.instance.platformDispatcher.locale.languageCode,
    );
    return Locale(code);
  }
}
