import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/theme/tokens/app_colors.dart';
import 'package:todo_tasks/theme/tokens/app_typography.dart';

/// Builds the light and dark themes from the palette tokens. Every component
/// theme here reads a token, so a widget that forgets to read one still lands
/// on the right colour.
class AppTheme {
  const AppTheme._();

  static ThemeData build({
    required Brightness brightness,
    required bool arabic,
  }) {
    final colors = AppColorTokens.of(brightness);
    final textTheme = AppTypography.textTheme(colors: colors, arabic: arabic);
    final radius = BorderRadius.circular(16);

    final scheme = ColorScheme.fromSeed(
      seedColor: colors.accent,
      brightness: brightness,
    ).copyWith(
      primary: colors.primary,
      onPrimary: colors.onPrimary,
      secondary: colors.accent,
      onSecondary: colors.onAccent,
      surface: colors.surface,
      onSurface: colors.textPrimary,
      error: colors.error,
      onError: colors.onPrimary,
      outline: colors.borderStrong,
    );

    OutlineInputBorder fieldBorder(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: AppTypography.fontFamily,
      textTheme: textTheme,
      scaffoldBackgroundColor: colors.background,
      canvasColor: colors.surface,
      dividerColor: colors.border,
      disabledColor: colors.textMuted,
      splashFactory: NoSplash.splashFactory,
      // Overlays are translucent washes from the palette, never an opaque
      // surface colour: an opaque one painted over a filled button washes the
      // label out.
      highlightColor: colors.pressedOverlay,
      hoverColor: colors.hoverOverlay,
      focusColor: colors.hoverOverlay,
      extensions: <ThemeExtension<dynamic>>[colors],
      visualDensity: VisualDensity.standard,
      iconTheme: IconThemeData(color: colors.textSecondary, size: 20),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surface,
        isDense: true,
        hintStyle: textTheme.bodyMedium?.copyWith(color: colors.textMuted),
        labelStyle: textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        border: fieldBorder(colors.border),
        enabledBorder: fieldBorder(colors.border),
        disabledBorder: fieldBorder(colors.border),
        focusedBorder: fieldBorder(colors.accent, 1.6),
        errorBorder: fieldBorder(colors.error),
        focusedErrorBorder: fieldBorder(colors.error, 1.6),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: colors.accent,
        selectionColor: colors.accent.withValues(alpha: 0.24),
        selectionHandleColor: colors.accent,
      ),
      scrollbarTheme: ScrollbarThemeData(
        thickness: const WidgetStatePropertyAll<double>(8),
        radius: const Radius.circular(4),
        thumbColor: WidgetStatePropertyAll<Color>(
          colors.borderStrong.withValues(alpha: 0.8),
        ),
        crossAxisMargin: 2,
      ),
      tooltipTheme: TooltipThemeData(
        waitDuration: const Duration(milliseconds: 450),
        decoration: BoxDecoration(
          color: colors.surfaceRaised,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: colors.border),
        ),
        textStyle: textTheme.bodySmall?.copyWith(color: colors.textPrimary),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      ),
      // Text and outline buttons are quiet by default: the brand ink, not the
      // coral, which is kept for the one primary action on a screen.
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: colors.accent),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.accent,
          side: BorderSide(color: colors.border),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: colors.border),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: colors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: radius.topLeft),
          side: BorderSide(color: colors.border),
        ),
      ),
      cardTheme: CardThemeData(
        color: colors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: colors.border),
        ),
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: colors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: const RoundedRectangleBorder(),
        endShape: const RoundedRectangleBorder(),
      ),
      dividerTheme: DividerThemeData(
        color: colors.border,
        thickness: 1,
        space: 1,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: colors.textSecondary,
        textColor: colors.textPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: colors.border),
        ),
        headerBackgroundColor: colors.accent,
        headerForegroundColor: colors.onAccent,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: colors.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        textStyle: textTheme.bodyMedium,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: colors.border),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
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
      ),
      checkboxTheme: CheckboxThemeData(
        side: BorderSide(color: colors.borderStrong, width: 1.4),
        fillColor: WidgetStatePropertyAll<Color>(colors.accent),
        checkColor: WidgetStatePropertyAll<Color>(colors.onAccent),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      switchTheme: SwitchThemeData(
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
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: colors.accent),
    );
  }
}
