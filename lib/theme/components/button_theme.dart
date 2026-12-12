import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/theme/tokens/app_colors.dart';

/// Text and outline buttons are quiet by default: the brand ink, not the
/// coral, which is kept for the one primary action on a screen.
TextButtonThemeData buildTextButtonTheme(AppColorTokens colors) {
  return TextButtonThemeData(
    style: TextButton.styleFrom(foregroundColor: colors.accent),
  );
}

OutlinedButtonThemeData buildOutlinedButtonTheme(AppColorTokens colors) {
  return OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: colors.accent,
      side: BorderSide(color: colors.border),
    ),
  );
}
