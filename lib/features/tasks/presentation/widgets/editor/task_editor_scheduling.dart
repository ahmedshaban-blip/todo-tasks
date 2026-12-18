import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/presentation/date_labels.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/editor/date_field_button.dart';
import 'package:todo_tasks/shared/widgets/inputs/field_label.dart';
import 'package:todo_tasks/theme/extensions/app_theme_extension.dart';
import 'package:todo_tasks/theme/tokens/app_radius.dart';

/// The days a task is planned for and due, its state and its priority.
class TaskEditorScheduling extends StatelessWidget {
  const TaskEditorScheduling({
    super.key,
    required this.scheduled,
    required this.due,
    required this.today,
    required this.status,
    required this.priority,
    required this.onPickDate,
    required this.onClearScheduled,
    required this.onClearDue,
    required this.onStatus,
    required this.onPriority,
  });

  final DateTime? scheduled;
  final DateTime? due;
  final DateTime today;
  final TaskStatus status;
  final TaskPriority priority;
  final Future<void> Function({required bool due}) onPickDate;
  final VoidCallback onClearScheduled;
  final VoidCallback onClearDue;
  final ValueChanged<TaskStatus> onStatus;
  final ValueChanged<TaskPriority> onPriority;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const SizedBox(height: 18),
        Row(
          children: <Widget>[
            Expanded(
              child: DateFieldButton(
                label: l10n.scheduledDay,
                value: scheduled,
                today: today,
                onPressed: () => onPickDate(due: false),
                onClear: onClearScheduled,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DateFieldButton(
                label: l10n.dueDate,
                value: due,
                today: today,
                onPressed: () => onPickDate(due: true),
                onClear: onClearDue,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        FieldLabel(l10n.status),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: <Widget>[
            for (final item in TaskStatus.values)
              _SelectorChip(
                selected: item == status,
                label: DateLabels.status(item, l10n),
                icon: switch (item) {
                  TaskStatus.notStarted => Icons.radio_button_unchecked,
                  TaskStatus.inProgress => Icons.timelapse_rounded,
                  TaskStatus.done => Icons.check_circle_outline,
                  TaskStatus.cancelled => Icons.block_rounded,
                },
                accentColor: switch (item) {
                  TaskStatus.notStarted => colors.textSecondary,
                  TaskStatus.inProgress => colors.warning,
                  TaskStatus.done => colors.success,
                  TaskStatus.cancelled => colors.textMuted,
                },
                onTap: () => onStatus(item),
              ),
          ],
        ),
        const SizedBox(height: 16),
        FieldLabel(l10n.priority),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: <Widget>[
            for (final item in TaskPriority.values)
              _SelectorChip(
                selected: item == priority,
                label: DateLabels.priority(item, l10n),
                icon: item == TaskPriority.none
                    ? Icons.outlined_flag_rounded
                    : Icons.flag_rounded,
                accentColor: switch (item) {
                  TaskPriority.high => colors.error,
                  TaskPriority.medium => colors.warning,
                  TaskPriority.low => colors.info,
                  TaskPriority.none => colors.textMuted,
                },
                onTap: () => onPriority(item),
              ),
          ],
        ),
        const SizedBox(height: 18),
      ],
    );
  }
}

class _SelectorChip extends StatelessWidget {
  const _SelectorChip({
    required this.selected,
    required this.label,
    required this.icon,
    required this.accentColor,
    required this.onTap,
  });

  final bool selected;
  final String label;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.smallRadius,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsetsDirectional.fromSTEB(10, 7, 12, 7),
        decoration: BoxDecoration(
          color: selected ? colors.selected : colors.surface,
          borderRadius: AppRadius.smallRadius,
          border: Border.all(
            color: selected ? accentColor : colors.border,
            width: selected ? 1.3 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              icon,
              size: 15,
              color: selected ? accentColor : colors.textMuted,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: selected ? colors.textPrimary : colors.textSecondary,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
