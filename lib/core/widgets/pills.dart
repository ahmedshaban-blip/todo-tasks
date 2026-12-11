import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/theme/app_colors.dart';

/// A small label with an icon, used for dates, statuses and counts on a row.
class Pill extends StatelessWidget {
  const Pill({
    super.key,
    required this.label,
    required this.foreground,
    required this.background,
    this.icon,
    this.dense = false,
  });

  final String label;
  final Color foreground;
  final Color background;
  final IconData? icon;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: EdgeInsetsDirectional.only(
        start: dense ? 6 : 7,
        end: dense ? 7 : 8,
        top: dense ? 2 : 3,
        bottom: dense ? 2 : 3,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: dense ? 11 : 12.5, color: foreground),
            const SizedBox(width: 4),
          ],
          // A pill has to give way on a phone: it sits in a wrap beside the
          // status ring and the row menu, which leaves little room.
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: (dense ? textTheme.labelSmall : textTheme.labelMedium)
                  ?.copyWith(color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}

/// Priority as a small flag: high reads as urgent, low stays quiet.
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
        borderRadius: BorderRadius.circular(999),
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
