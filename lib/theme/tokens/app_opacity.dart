/// The translucency the system uses.
///
/// Two alphas, not a scatter of decimals in widgets: a wash that sits under a
/// label, and the ring that marks a selected row. They live here because a
/// contrast check has to blend the same value the widget paints, and because a
/// new alpha is a design decision.
class AppOpacity {
  const AppOpacity._();

  /// The focus ring drawn around a selected row. Light reads 3.40:1 over the
  /// selected surface and dark 3.58:1, both past the 3:1 a state indicator
  /// needs, while the wash stays soft enough not to read as a second border.
  static const double rowFocusRing = 0.65;
}
