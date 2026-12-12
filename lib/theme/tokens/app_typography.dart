import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/theme/tokens/app_colors.dart';

/// IBM Plex Sans Arabic for both languages: it covers Latin and Arabic in one
/// family, so mixed rows do not swap typefaces mid-line. Arabic gets a taller
/// line height than Latin because its diacritics and ascenders need the room.
class AppTypography {
  const AppTypography._();

  static const String fontFamily = 'IBMPlexSansArabic';

  static const double arabicLineHeight = 1.5;
  static const double latinLineHeight = 1.35;

  static TextTheme textTheme({
    required AppColorTokens colors,
    required bool arabic,
  }) {
    final height = arabic ? arabicLineHeight : latinLineHeight;

    TextStyle style(
      double size,
      FontWeight weight, {
      Color? color,
      double? lineHeight,
      double letterSpacing = 0,
    }) {
      return TextStyle(
        fontFamily: fontFamily,
        fontSize: size,
        fontWeight: weight,
        height: lineHeight ?? height,
        color: color ?? colors.textPrimary,
        letterSpacing: letterSpacing,
      );
    }

    return TextTheme(
      displaySmall: style(30, FontWeight.w600, lineHeight: 1.2),
      headlineMedium: style(24, FontWeight.w600, lineHeight: 1.25),
      headlineSmall: style(20, FontWeight.w600, lineHeight: 1.3),
      titleLarge: style(18, FontWeight.w600, lineHeight: 1.35),
      titleMedium: style(15.5, FontWeight.w600),
      titleSmall: style(14, FontWeight.w500),
      bodyLarge: style(15, FontWeight.w400),
      bodyMedium: style(14, FontWeight.w400),
      bodySmall: style(12.5, FontWeight.w400, color: colors.textSecondary),
      labelLarge: style(13.5, FontWeight.w600, letterSpacing: 0.2),
      labelMedium: style(12.5, FontWeight.w500),
      labelSmall: style(11.5, FontWeight.w500, letterSpacing: 0.3),
    );
  }
}
