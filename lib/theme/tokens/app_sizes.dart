/// The sizes the system fixes: control heights, icon sizes and the width at
/// which the shell changes shape.
class AppSizes {
  const AppSizes._();

  /// Below this the sidebar becomes a drawer and the header stacks.
  static const double compactBreakpoint = 720;

  /// The icon size the theme sets, and the one small icons use inline.
  static const double icon = 20;
  static const double iconSmall = 16;
  static const double iconTiny = 12.5;

  /// The width of the sidebar on a wide window.
  static const double sidebarWidth = 248;

  /// A hairline border, everywhere.
  static const double hairline = 1;
}
