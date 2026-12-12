import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/theme/components/button_theme.dart';
import 'package:todo_tasks/theme/components/card_theme.dart';
import 'package:todo_tasks/theme/components/dialog_theme.dart';
import 'package:todo_tasks/theme/components/input_theme.dart';
import 'package:todo_tasks/theme/components/scrollbar_theme.dart';
import 'package:todo_tasks/theme/tokens/app_colors.dart';
import 'package:todo_tasks/theme/tokens/app_typography.dart';
import 'package:todo_tasks/theme/tokens/app_radius.dart';

/// Assembles the light and dark themes from the tokens and the component
/// themes. Every component theme reads a token, so a widget that forgets to
/// read one still lands on the right colour.
class AppTheme {
  const AppTheme._();

  static ThemeData build({
    required Brightness brightness,
    required bool arabic,
  }) {
    final colors = AppColorTokens.of(brightness);
    final textTheme = AppTypography.textTheme(colors: colors, arabic: arabic);
    final radius = AppRadius.cardRadius;

    final scheme =
        ColorScheme.fromSeed(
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
      inputDecorationTheme: buildInputDecorationTheme(
        colors,
        textTheme,
        radius,
      ),
      textSelectionTheme: buildTextSelectionTheme(colors),
      checkboxTheme: buildCheckboxTheme(colors),
      switchTheme: buildSwitchTheme(colors),
      scrollbarTheme: buildScrollbarTheme(colors),
      progressIndicatorTheme: buildProgressIndicatorTheme(colors),
      tooltipTheme: buildTooltipTheme(colors, textTheme),
      textButtonTheme: buildTextButtonTheme(colors),
      outlinedButtonTheme: buildOutlinedButtonTheme(colors),
      dialogTheme: buildDialogTheme(colors, radius),
      bottomSheetTheme: buildBottomSheetTheme(colors, radius),
      popupMenuTheme: buildPopupMenuTheme(colors, textTheme, radius),
      snackBarTheme: buildSnackBarTheme(colors, textTheme, radius),
      datePickerTheme: buildDatePickerTheme(colors, radius),
      cardTheme: buildCardTheme(colors, radius),
      drawerTheme: buildDrawerTheme(colors),
      dividerTheme: buildDividerTheme(colors),
      listTileTheme: buildListTileTheme(colors),
    );
  }
}
