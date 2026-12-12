import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/theme/tokens/app_colors.dart';

DialogThemeData buildDialogTheme(AppColorTokens colors, BorderRadius radius) {
  return DialogThemeData(
    backgroundColor: colors.surface,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: radius,
      side: BorderSide(color: colors.border),
    ),
  );
}

BottomSheetThemeData buildBottomSheetTheme(
  AppColorTokens colors,
  BorderRadius radius,
) {
  return BottomSheetThemeData(
    backgroundColor: colors.surface,
    surfaceTintColor: Colors.transparent,
    modalBackgroundColor: colors.surface,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: radius.topLeft),
      side: BorderSide(color: colors.border),
    ),
  );
}

PopupMenuThemeData buildPopupMenuTheme(
  AppColorTokens colors,
  TextTheme textTheme,
  BorderRadius radius,
) {
  return PopupMenuThemeData(
    color: colors.surfaceRaised,
    surfaceTintColor: Colors.transparent,
    textStyle: textTheme.bodyMedium,
    shape: RoundedRectangleBorder(
      borderRadius: radius,
      side: BorderSide(color: colors.border),
    ),
  );
}

TooltipThemeData buildTooltipTheme(AppColorTokens colors, TextTheme textTheme) {
  return TooltipThemeData(
    waitDuration: const Duration(milliseconds: 450),
    decoration: BoxDecoration(
      color: colors.surfaceRaised,
      borderRadius: BorderRadius.circular(6),
      border: Border.all(color: colors.border),
    ),
    textStyle: textTheme.bodySmall?.copyWith(color: colors.textPrimary),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
  );
}

SnackBarThemeData buildSnackBarTheme(
  AppColorTokens colors,
  TextTheme textTheme,
  BorderRadius radius,
) {
  return SnackBarThemeData(
    backgroundColor: colors.surfaceRaised,
    contentTextStyle:
        textTheme.bodyMedium?.copyWith(color: colors.textPrimary),
    actionTextColor: colors.accent,
    behavior: SnackBarBehavior.floating,
    elevation: 0,
    insetPadding: const EdgeInsets.all(16),
    shape: RoundedRectangleBorder(
      borderRadius: radius,
      side: BorderSide(color: colors.border),
    ),
  );
}

DatePickerThemeData buildDatePickerTheme(
  AppColorTokens colors,
  BorderRadius radius,
) {
  return DatePickerThemeData(
    backgroundColor: colors.surface,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: radius,
      side: BorderSide(color: colors.border),
    ),
    headerBackgroundColor: colors.accent,
    headerForegroundColor: colors.onAccent,
  );
}
