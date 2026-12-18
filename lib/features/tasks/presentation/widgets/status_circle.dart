import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/presentation/date_labels.dart';
import 'package:todo_tasks/theme/extensions/app_theme_extension.dart';
import 'package:todo_tasks/theme/tokens/app_radius.dart';

/// The round control that marks a task done, in progress, cancelled, or not
/// started. A tap toggles done; a long press or secondary click opens a quick
/// picker for all four statuses when [onStatusSelected] is provided.
class StatusCircle extends StatelessWidget {
  const StatusCircle({
    super.key,
    required this.task,
    required this.onTap,
    this.onStatusSelected,
    this.isOverdue = false,
    this.size = 22,
    this.hitSize,
  });

  final Task task;
  final VoidCallback onTap;
  final ValueChanged<TaskStatus>? onStatusSelected;
  final bool isOverdue;
  final double size;

  /// The area a tap can land in. A mouse can hit the 30 pixel ring; a finger
  /// needs at least 44, so a phone row passes a larger box while the ring
  /// itself keeps its size.
  final double? hitSize;

  Future<void> _showStatusMenu(
    BuildContext context,
    Offset globalPosition,
  ) async {
    final onSelected = onStatusSelected;
    if (onSelected == null) return;
    final colors = context.colors;
    final l10n = context.l10n;
    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (overlay == null) return;

    final chosen = await showMenu<TaskStatus>(
      context: context,
      color: colors.surfaceRaised,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.smallRadius,
        side: BorderSide(color: colors.border),
      ),
      position: RelativeRect.fromRect(
        Rect.fromLTWH(globalPosition.dx, globalPosition.dy, 1, 1),
        Offset.zero & overlay.size,
      ),
      items: <PopupMenuEntry<TaskStatus>>[
        for (final status in TaskStatus.values)
          PopupMenuItem<TaskStatus>(
            value: status,
            height: 36,
            child: Row(
              children: <Widget>[
                Icon(
                  switch (status) {
                    TaskStatus.notStarted => Icons.radio_button_unchecked,
                    TaskStatus.inProgress => Icons.timelapse_rounded,
                    TaskStatus.done => Icons.check_circle_outline,
                    TaskStatus.cancelled => Icons.block_rounded,
                  },
                  size: 16,
                  color: switch (status) {
                    TaskStatus.notStarted => colors.textSecondary,
                    TaskStatus.inProgress => colors.warning,
                    TaskStatus.done => colors.success,
                    TaskStatus.cancelled => colors.textMuted,
                  },
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    DateLabels.status(status, l10n),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: status == task.status
                          ? FontWeight.w600
                          : FontWeight.w400,
                      color: status == task.status
                          ? colors.textPrimary
                          : colors.textSecondary,
                    ),
                  ),
                ),
                if (status == task.status)
                  Icon(Icons.check_rounded, size: 15, color: colors.accent),
              ],
            ),
          ),
      ],
    );

    if (chosen != null && chosen != task.status) {
      onSelected(chosen);
    }
  }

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

    final circle = Tooltip(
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

    if (onStatusSelected == null) return circle;

    return GestureDetector(
      onSecondaryTapDown: (details) =>
          _showStatusMenu(context, details.globalPosition),
      onLongPressStart: (details) =>
          _showStatusMenu(context, details.globalPosition),
      child: circle,
    );
  }
}
