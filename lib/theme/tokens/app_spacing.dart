/// The spacing scale.
///
/// A 2px grid up to 8, then the usual steps. Widgets use these for gaps that
/// belong to the system; a gap that is specific to one screen's layout stays a
/// literal in that screen, because forcing it into a token would make the
/// token list lie about what the system is.
class AppSpacing {
  const AppSpacing._();

  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 6;
  static const double md = 8;
  static const double lg = 12;
  static const double xl = 14;
  static const double xxl = 16;
  static const double xxxl = 20;
  static const double huge = 24;
  static const double giant = 32;
}
