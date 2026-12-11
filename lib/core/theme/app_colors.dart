import 'package:material_ui/material_ui.dart';

part 'app_colors_copy.dart';
part 'app_palettes.dart';

/// The semantic colour tokens for Palette 5, Deep Slate and Muted Luxury.
///
/// Widgets never build a colour by hand: they read a token from here through
/// `context.colors`, so light and dark stay in step and the 60-30-10 split is
/// decided in one place.
@immutable
class AppColorTokens extends ThemeExtension<AppColorTokens>
    with _AppColorTokensCopy {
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
  @override
  final Color background;

  /// 30%: cards, the sidebar, dialogs.
  @override
  final Color surface;
  @override
  final Color surfaceSubtle;
  @override
  final Color surfaceRaised;

  /// Interaction states for rows and list items.
  @override
  final Color hover;
  @override
  final Color selected;

  /// Translucent washes painted over whatever is underneath, for buttons and
  /// other widgets that cannot change their own fill. They are dark on light
  /// and light on dark, so a hover always moves away from the label colour
  /// instead of towards it.
  @override
  final Color hoverOverlay;
  @override
  final Color pressedOverlay;

  @override
  final Color border;
  @override
  final Color borderStrong;

  @override
  final Color textPrimary;
  @override
  final Color textSecondary;
  @override
  final Color textMuted;

  /// 7%: primary actions.
  @override
  final Color primary;
  @override
  final Color onPrimary;
  @override
  final Color primaryHover;

  /// 3%: the luxury accent, used for focus and the active item.
  @override
  final Color accent;
  @override
  final Color onAccent;

  @override
  final Color success;
  @override
  final Color successSubtle;
  @override
  final Color warning;
  @override
  final Color warningSubtle;
  @override
  final Color error;
  @override
  final Color errorSubtle;
  @override
  final Color info;
  @override
  final Color infoSubtle;

  @override
  final Color focusRing;
  @override
  final Color shadow;
  @override
  final Color scrim;

  static const AppColorTokens light = appLightPalette;

  static const AppColorTokens dark = appDarkPalette;

  static AppColorTokens of(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;


}

extension AppColorsContext on BuildContext {
  AppColorTokens get colors =>
      Theme.of(this).extension<AppColorTokens>() ?? AppColorTokens.light;
}
