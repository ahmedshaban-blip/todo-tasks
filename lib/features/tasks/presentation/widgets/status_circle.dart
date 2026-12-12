import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/theme/extensions/app_theme_extension.dart';

/// The round control that marks a task done, in progress, cancelled, or not
/// started. It is the one place a task's state can be changed with one click.
class StatusCircle extends StatelessWidget {
  const StatusCircle({
    super.key,
    required this.task,
    required this.onTap,
    this.isOverdue = false,
    this.size = 22,
    this.hitSize,
  });

  final Task task;
  final VoidCallback onTap;
  final bool isOverdue;
  final double size;

  /// The area a tap can land in. A mouse can hit the 30 pixel ring; a finger
  /// needs at least 44, so a phone row passes a larger box while the ring
  /// itself keeps its size.
  final double? hitSize;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final Color ring;
    final Color fill;
    final Widget? mark;

    switch (task.status) {
      case TaskStatus.done:
        ring = colors.success;
        fill = colors.success;
        mark = Icon(Icons.check, size: size * 0.6, color: colors.background);
      case TaskStatus.cancelled:
        ring = colors.textMuted;
        fill = colors.textMuted;
        mark = Icon(Icons.close, size: size * 0.6, color: colors.background);
      case TaskStatus.inProgress:
        ring = colors.warning;
        fill = colors.warning.withValues(alpha: 0.14);
        mark = Center(
          child: Container(
            width: size * 0.34,
            height: size * 0.34,
            decoration: BoxDecoration(
              color: colors.warning,
              shape: BoxShape.circle,
            ),
          ),
        );
      case TaskStatus.notStarted:
        ring = isOverdue ? colors.error : colors.borderStrong;
        fill = Colors.transparent;
        mark = null;
    }

    return Tooltip(
      message: context.l10n.tooltipToggleDone,
      child: InkResponse(
        onTap: onTap,
        radius: size,
        containedInkWell: false,
        child: SizedBox(
          width: hitSize ?? size + 8,
          height: hitSize ?? size + 8,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: fill,
                shape: BoxShape.circle,
                border: Border.all(color: ring, width: 1.6),
              ),
              child: mark,
            ),
          ),
        ),
      ),
    );
  }
}
