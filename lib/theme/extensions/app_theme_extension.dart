import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/theme/tokens/app_colors.dart';

/// The palette, from any widget's context.
///
/// The tokens are a [ThemeExtension], so this is the one line a widget needs to
/// read `context.colors.textSecondary` instead of naming a colour.
extension AppColorsContext on BuildContext {
  AppColorTokens get colors =>
      Theme.of(this).extension<AppColorTokens>() ?? AppColorTokens.light;
}
