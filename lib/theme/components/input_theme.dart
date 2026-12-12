import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/theme/tokens/app_colors.dart';

/// The outline every field in the app draws: one radius, one hairline, and the
/// accent at a heavier weight when it has focus.
OutlineInputBorder fieldBorder(
  AppColorTokens colors,
  BorderRadius radius, [
  Color? color,
  double width = 1,
]) =>
    OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: color ?? colors.border, width: width),
    );

InputDecorationTheme buildInputDecorationTheme(
  AppColorTokens colors,
  TextTheme textTheme,
  BorderRadius radius,
) {
  return InputDecorationTheme(
    filled: true,
    fillColor: colors.surface,
    isDense: true,
    hintStyle: textTheme.bodyMedium?.copyWith(color: colors.textMuted),
    labelStyle: textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
    border: fieldBorder(colors, radius),
    enabledBorder: fieldBorder(colors, radius),
    disabledBorder: fieldBorder(colors, radius),
    focusedBorder: fieldBorder(colors, radius, colors.accent, 1.6),
    errorBorder: fieldBorder(colors, radius, colors.error),
    focusedErrorBorder: fieldBorder(colors, radius, colors.error, 1.6),
  );
}

TextSelectionThemeData buildTextSelectionTheme(AppColorTokens colors) {
  return TextSelectionThemeData(
    cursorColor: colors.accent,
    selectionColor: colors.accent.withValues(alpha: 0.24),
    selectionHandleColor: colors.accent,
  );
}

CheckboxThemeData buildCheckboxTheme(AppColorTokens colors) {
  return CheckboxThemeData(
    side: BorderSide(color: colors.borderStrong, width: 1.4),
    fillColor: WidgetStatePropertyAll<Color>(colors.accent),
    checkColor: WidgetStatePropertyAll<Color>(colors.onAccent),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
  );
}

SwitchThemeData buildSwitchTheme(AppColorTokens colors) {
  return SwitchThemeData(
    thumbColor: WidgetStateProperty.resolveWith<Color>((states) {
      if (states.contains(WidgetState.selected)) return colors.onAccent;
      return colors.textMuted;
    }),
    trackColor: WidgetStateProperty.resolveWith<Color>((states) {
      if (states.contains(WidgetState.selected)) return colors.accent;
      return colors.borderStrong;
    }),
    trackOutlineColor: const WidgetStatePropertyAll<Color>(
      Colors.transparent,
    ),
  );
}
