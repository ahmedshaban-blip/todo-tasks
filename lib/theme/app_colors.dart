import 'package:material_ui/material_ui.dart';

/// The semantic colour tokens for Palette 5, Deep Slate and Muted Luxury.
///
/// Widgets never build a colour by hand: they read a token from here through
/// `context.colors`, so light and dark stay in step and the 60-30-10 split is
/// decided in one place.
@immutable
class AppColorTokens extends ThemeExtension<AppColorTokens> {
  const AppColorTokens({
    required this.background,
    required this.surface,
    required this.surfaceSubtle,
    required this.surfaceRaised,
    required this.hover,
    required this.selected,
    required this.hoverOverlay,
    required this.pressedOverlay,
    required this.border,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.primary,
    required this.onPrimary,
    required this.primaryHover,
    required this.accent,
    required this.onAccent,
    required this.success,
    required this.successSubtle,
    required this.warning,
    required this.warningSubtle,
    required this.error,
    required this.errorSubtle,
    required this.info,
    required this.infoSubtle,
    required this.focusRing,
    required this.shadow,
    required this.scrim,
  });

  /// 60% of the screen: the canvas.
  final Color background;

  /// 30%: cards, the sidebar, dialogs.
  final Color surface;
  final Color surfaceSubtle;
  final Color surfaceRaised;

  /// Interaction states for rows and list items.
  final Color hover;
  final Color selected;

  /// Translucent washes painted over whatever is underneath, for buttons and
  /// other widgets that cannot change their own fill. They are dark on light
  /// and light on dark, so a hover always moves away from the label colour
  /// instead of towards it.
  final Color hoverOverlay;
  final Color pressedOverlay;

  final Color border;
  final Color borderStrong;

  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;

  /// 7%: primary actions.
  final Color primary;
  final Color onPrimary;
  final Color primaryHover;

  /// 3%: the luxury accent, used for focus and the active item.
  final Color accent;
  final Color onAccent;

  final Color success;
  final Color successSubtle;
  final Color warning;
  final Color warningSubtle;
  final Color error;
  final Color errorSubtle;
  final Color info;
  final Color infoSubtle;

  final Color focusRing;
  final Color shadow;
  final Color scrim;

  static const AppColorTokens light = AppColorTokens(
    background: Color(0xFFF4F5F7),
    surface: Color(0xFFFFFFFF),
    surfaceSubtle: Color(0xFFF9FAFB),
    surfaceRaised: Color(0xFFFFFFFF),
    hover: Color(0xFFEDEFF3),
    selected: Color(0xFFE6E9EF),
    hoverOverlay: Color(0x140F172A),
    pressedOverlay: Color(0x240F172A),
    border: Color(0xFFE3E6EB),
    borderStrong: Color(0xFFC9D0DA),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF475467),
    textMuted: Color(0xFF8A93A3),
    primary: Color(0xFF1E293B),
    onPrimary: Color(0xFFFFFFFF),
    primaryHover: Color(0xFF0F172A),
    accent: Color(0xFFB45309),
    onAccent: Color(0xFFFFFFFF),
    success: Color(0xFF15803D),
    successSubtle: Color(0xFFE8F6EC),
    warning: Color(0xFFB7791F),
    warningSubtle: Color(0xFFFDF6E3),
    error: Color(0xFFB42318),
    errorSubtle: Color(0xFFFDECEA),
    info: Color(0xFF1D4ED8),
    infoSubtle: Color(0xFFE9EFFD),
    focusRing: Color(0xFFD97706),
    shadow: Color(0x140F172A),
    scrim: Color(0x730F172A),
  );

  static const AppColorTokens dark = AppColorTokens(
    background: Color(0xFF0F1115),
    surface: Color(0xFF171A21),
    surfaceSubtle: Color(0xFF12151B),
    surfaceRaised: Color(0xFF1C2029),
    hover: Color(0xFF1D222B),
    selected: Color(0xFF232935),
    hoverOverlay: Color(0x1AFFFFFF),
    pressedOverlay: Color(0x29FFFFFF),
    border: Color(0xFF262B36),
    borderStrong: Color(0xFF39414F),
    textPrimary: Color(0xFFE7EBF2),
    textSecondary: Color(0xFFA3ACBA),
    textMuted: Color(0xFF737D8C),
    primary: Color(0xFFE2E8F0),
    onPrimary: Color(0xFF0F1115),
    primaryHover: Color(0xFFF5F7FA),
    accent: Color(0xFFD97706),
    onAccent: Color(0xFF10131A),
    success: Color(0xFF4ADE80),
    successSubtle: Color(0xFF12271A),
    warning: Color(0xFFFBBF24),
    warningSubtle: Color(0xFF2A2410),
    error: Color(0xFFF87171),
    errorSubtle: Color(0xFF2C1517),
    info: Color(0xFF93C5FD),
    infoSubtle: Color(0xFF141D2F),
    focusRing: Color(0xFFF59E0B),
    shadow: Color(0x66000000),
    scrim: Color(0x99000000),
  );

  static AppColorTokens of(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;

  @override
  AppColorTokens copyWith({
    Color? background,
    Color? surface,
    Color? surfaceSubtle,
    Color? surfaceRaised,
    Color? hover,
    Color? selected,
    Color? hoverOverlay,
    Color? pressedOverlay,
    Color? border,
    Color? borderStrong,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? primary,
    Color? onPrimary,
    Color? primaryHover,
    Color? accent,
    Color? onAccent,
    Color? success,
    Color? successSubtle,
    Color? warning,
    Color? warningSubtle,
    Color? error,
    Color? errorSubtle,
    Color? info,
    Color? infoSubtle,
    Color? focusRing,
    Color? shadow,
    Color? scrim,
  }) {
    return AppColorTokens(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      surfaceRaised: surfaceRaised ?? this.surfaceRaised,
      hover: hover ?? this.hover,
      selected: selected ?? this.selected,
      hoverOverlay: hoverOverlay ?? this.hoverOverlay,
      pressedOverlay: pressedOverlay ?? this.pressedOverlay,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      primaryHover: primaryHover ?? this.primaryHover,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      success: success ?? this.success,
      successSubtle: successSubtle ?? this.successSubtle,
      warning: warning ?? this.warning,
      warningSubtle: warningSubtle ?? this.warningSubtle,
      error: error ?? this.error,
      errorSubtle: errorSubtle ?? this.errorSubtle,
      info: info ?? this.info,
      infoSubtle: infoSubtle ?? this.infoSubtle,
      focusRing: focusRing ?? this.focusRing,
      shadow: shadow ?? this.shadow,
      scrim: scrim ?? this.scrim,
    );
  }

  @override
  AppColorTokens lerp(ThemeExtension<AppColorTokens>? other, double t) {
    if (other is! AppColorTokens) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t) ?? a;
    return AppColorTokens(
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      surfaceSubtle: mix(surfaceSubtle, other.surfaceSubtle),
      surfaceRaised: mix(surfaceRaised, other.surfaceRaised),
      hover: mix(hover, other.hover),
      selected: mix(selected, other.selected),
      hoverOverlay: mix(hoverOverlay, other.hoverOverlay),
      pressedOverlay: mix(pressedOverlay, other.pressedOverlay),
      border: mix(border, other.border),
      borderStrong: mix(borderStrong, other.borderStrong),
      textPrimary: mix(textPrimary, other.textPrimary),
      textSecondary: mix(textSecondary, other.textSecondary),
      textMuted: mix(textMuted, other.textMuted),
      primary: mix(primary, other.primary),
      onPrimary: mix(onPrimary, other.onPrimary),
      primaryHover: mix(primaryHover, other.primaryHover),
      accent: mix(accent, other.accent),
      onAccent: mix(onAccent, other.onAccent),
      success: mix(success, other.success),
      successSubtle: mix(successSubtle, other.successSubtle),
      warning: mix(warning, other.warning),
      warningSubtle: mix(warningSubtle, other.warningSubtle),
      error: mix(error, other.error),
      errorSubtle: mix(errorSubtle, other.errorSubtle),
      info: mix(info, other.info),
      infoSubtle: mix(infoSubtle, other.infoSubtle),
      focusRing: mix(focusRing, other.focusRing),
      shadow: mix(shadow, other.shadow),
      scrim: mix(scrim, other.scrim),
    );
  }
}

extension AppColorsContext on BuildContext {
  AppColorTokens get colors =>
      Theme.of(this).extension<AppColorTokens>() ?? AppColorTokens.light;
}
