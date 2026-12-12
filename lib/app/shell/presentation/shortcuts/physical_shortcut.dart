import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// A shortcut bound to a physical key rather than a logical one.
///
/// Logical keys follow the active keyboard layout, so Ctrl+Z on an Arabic layout
/// arrives as the key that types ز. Binding the physical key means the same
/// combination works whatever layout the user switched to.
class PhysicalShortcut extends ShortcutActivator {
  const PhysicalShortcut(
    this.key, {
    this.control = false,
    this.shift = false,
    this.alt = false,
    this.meta = false,
    this.when,
  });

  final PhysicalKeyboardKey key;
  final bool control;
  final bool shift;
  final bool alt;
  final bool meta;

  /// An extra condition, checked when the key is pressed. Single-key shortcuts
  /// use it to stand aside while a text field has the keyboard.
  final bool Function()? when;

  @override
  bool accepts(KeyEvent event, HardwareKeyboard state) {
    if (event is! KeyDownEvent) return false;
    if (event.physicalKey != key) return false;
    final condition = when;
    if (condition != null && !condition()) return false;
    if (state.isControlPressed != control) return false;
    if (state.isShiftPressed != shift) return false;
    if (state.isAltPressed != alt) return false;
    if (state.isMetaPressed != meta) return false;
    return true;
  }

  @override
  String debugDescribeKeys() {
    final parts = <String>[
      if (control) 'Ctrl',
      if (shift) 'Shift',
      if (alt) 'Alt',
      if (meta) 'Meta',
      key.debugName ?? 'Key',
    ];
    return parts.join('+');
  }

  @override
  bool operator ==(Object other) =>
      other is PhysicalShortcut &&
      other.key == key &&
      other.control == control &&
      other.shift == shift &&
      other.alt == alt &&
      other.meta == meta;

  @override
  int get hashCode => Object.hash(key, control, shift, alt, meta);
}
