import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/theme/app_colors.dart';

/// One of the chips a settings choice is made of.
class SettingsChoice extends StatelessWidget {
  const SettingsChoice({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      labelStyle: textTheme.labelMedium?.copyWith(
        color: selected ? colors.onPrimary : colors.textSecondary,
      ),
      selectedColor: colors.primary,
      backgroundColor: colors.background,
      side: BorderSide(color: selected ? colors.primary : colors.border),
    );
  }
}
