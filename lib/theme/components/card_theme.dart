import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/theme/tokens/app_colors.dart';
import 'package:todo_tasks/theme/tokens/app_radius.dart';

CardThemeData buildCardTheme(AppColorTokens colors, BorderRadius radius) {
  return CardThemeData(
    color: colors.surface,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: radius,
      side: BorderSide(color: colors.border),
    ),
  );
}

DrawerThemeData buildDrawerTheme(AppColorTokens colors) {
  return DrawerThemeData(
    backgroundColor: colors.background,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    shape: const RoundedRectangleBorder(),
    endShape: const RoundedRectangleBorder(),
  );
}

DividerThemeData buildDividerTheme(AppColorTokens colors) {
  return DividerThemeData(color: colors.border, thickness: 1, space: 1);
}

ListTileThemeData buildListTileTheme(AppColorTokens colors) {
  return ListTileThemeData(
    iconColor: colors.textSecondary,
    textColor: colors.textPrimary,
    shape: RoundedRectangleBorder(borderRadius: AppRadius.controlRadius),
  );
}
