/// Whether two lists hold equal values in the same order.
///
/// A pure-Dart stand-in for `package:flutter/foundation.dart`'s `listEquals`,
/// so the domain entities can compare themselves without importing Flutter.
bool listEquals<T>(List<T>? a, List<T>? b) {
  if (identical(a, b)) return true;
  if (a == null || b == null) return false;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
