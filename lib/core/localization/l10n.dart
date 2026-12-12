import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/localization/app_localizations.dart';

export 'package:todo_tasks/core/localization/app_localizations.dart';

extension AppLocalizationsContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);

  /// True when the interface is Arabic. Note that this is about the *interface*;
  /// the direction of a task's own text comes from the text itself.
  bool get isArabicInterface =>
      Localizations.localeOf(this).languageCode == 'ar';
}
