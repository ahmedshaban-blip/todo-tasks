import 'package:material_ui/material_ui.dart';

/// The system has no shadows.
///
/// The brand guide is explicit: flat surfaces separated by a hairline border,
/// no heavy drop shadows. This file exists so that "no shadow" is a stated
/// decision rather than an omission, and so a widget that wants depth reaches
/// for [none] instead of inventing an elevation.
class AppShadows {
  const AppShadows._();

  static const List<BoxShadow> none = <BoxShadow>[];

  /// The elevation every surface uses: zero.
  static const double elevation = 0;
}
