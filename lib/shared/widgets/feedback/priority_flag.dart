import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/shared/widgets/feedback/pill.dart';
import 'package:todo_tasks/theme/extensions/app_theme_extension.dart';

/// A small label with an icon, used for dates, statuses and counts on a row.
class PriorityFlag extends StatelessWidget {
  const PriorityFlag({super.key, required this.level, required this.label});

  final int level;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (Color foreground, Color background) = switch (level) {
      3 => (colors.error, colors.errorSubtle),
      2 => (colors.warning, colors.warningSubtle),
      _ => (colors.info, colors.infoSubtle),
    };
    return Pill(
      label: label,
      icon: Icons.flag_rounded,
      foreground: foreground,
      background: background,
      dense: true,
    );
  }
}
