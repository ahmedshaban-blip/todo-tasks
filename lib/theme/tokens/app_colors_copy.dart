part of 'app_colors.dart';

/// copyWith and lerp for the palette.
///
/// They are the same table as [AppColorTokens] and belong to it, but they list
/// every token, so they live here to keep the table itself readable. The
/// getters are the class's own fields.
mixin _AppColorTokensCopy on ThemeExtension<AppColorTokens> {
  Color get background;
  Color get surface;
  Color get surfaceSubtle;
  Color get surfaceRaised;
  Color get hover;
  Color get selected;
  Color get hoverOverlay;
  Color get pressedOverlay;
  Color get border;
  Color get borderStrong;
  Color get textPrimary;
  Color get textSecondary;
  Color get textMuted;
  Color get primary;
  Color get onPrimary;
  Color get primaryHover;
  Color get accent;
  Color get onAccent;
  Color get success;
  Color get successSubtle;
  Color get warning;
  Color get warningSubtle;
  Color get error;
  Color get errorSubtle;
  Color get info;
  Color get infoSubtle;
  Color get focusRing;
  Color get shadow;
  Color get scrim;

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
    if (other is! AppColorTokens) return this as AppColorTokens;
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
