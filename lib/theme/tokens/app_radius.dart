import 'package:material_ui/material_ui.dart';

/// The radii the system uses.
///
/// Four values, not eight: a card and a dialog share [card], a row's inner
/// surface uses [control], a small chip uses [small], and a pill is fully
/// round. A new radius is a design decision, so it belongs here rather than in
/// a widget.
class AppRadius {
  const AppRadius._();

  /// Cards, dialogs, sheets and fields: the 16 the brand guide asks for.
  static const double card = 16;

  /// Controls inside a card: buttons, list rows, menus.
  static const double control = 12;

  /// Small surfaces: badges, tags, checkboxes.
  static const double small = 8;

  /// A fully round pill.
  static const double pill = 999;

  static const BorderRadius cardRadius = BorderRadius.all(
    Radius.circular(card),
  );
  static const BorderRadius controlRadius = BorderRadius.all(
    Radius.circular(control),
  );
  static const BorderRadius smallRadius = BorderRadius.all(
    Radius.circular(small),
  );
  static const BorderRadius pillRadius = BorderRadius.all(
    Radius.circular(pill),
  );
}
