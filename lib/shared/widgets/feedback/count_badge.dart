import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/theme/tokens/app_radius.dart';
import 'package:todo_tasks/theme/extensions/app_theme_extension.dart';

/// A small label with an icon, used for dates, statuses and counts on a row.
class CountBadge extends StatelessWidget {
  const CountBadge({super.key, required this.count, required this.selected});

  final int count;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    if (count == 0) return const SizedBox.shrink();
    return Container(
      constraints: const BoxConstraints(minWidth: 24),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: selected
            ? colors.accent.withValues(alpha: 0.14)
            : colors.background,
        borderRadius: AppRadius.pillRadius,
      ),
      child: Text(
        '$count',
        textAlign: TextAlign.center,
        style: textTheme.labelSmall?.copyWith(
          color: selected ? colors.accent : colors.textSecondary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
