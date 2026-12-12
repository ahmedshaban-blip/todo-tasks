import 'package:material_ui/material_ui.dart';

/// One thing the palette can do, as the shell describes it.
class PaletteCommand {
  const PaletteCommand({
    required this.id,
    required this.label,
    required this.icon,
    this.shortcut,
  });

  final String id;
  final String label;
  final IconData icon;
  final String? shortcut;
}
