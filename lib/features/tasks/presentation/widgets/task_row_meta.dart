import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/shared/widgets/feedback/pill.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/domain/task_queries.dart';
import 'package:todo_tasks/core/utils/date_x.dart';
import 'package:todo_tasks/features/tasks/presentation/date_labels.dart';
import 'package:todo_tasks/shared/widgets/feedback/priority_flag.dart';
import 'package:todo_tasks/theme/extensions/app_theme_extension.dart';

/// The line of small pills under a task's title: its state, how late it is,
/// its checklist progress and its tags.
class TaskRowMeta extends StatelessWidget {
  const TaskRowMeta({super.key, required this.task, required this.today});

  final Task task;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final late = TaskQueries.daysLate(task, today);
    final arabic = context.isArabicInterface;

    final meta = <Widget>[
      if (task.status == TaskStatus.inProgress)
        Pill(
          label: l10n.statusInProgress,
          icon: Icons.timelapse_rounded,
          foreground: colors.warning,
          background: colors.warningSubtle,
          dense: true,
        ),
      if (task.status == TaskStatus.cancelled)
        Pill(
          label: l10n.statusCancelled,
          icon: Icons.block_rounded,
          foreground: colors.textSecondary,
          background: colors.surfaceSubtle,
          dense: true,
        ),
      if (task.priority != TaskPriority.none)
        PriorityFlag(
          level: task.priority.index,
          label: DateLabels.priority(task.priority, l10n),
        ),
      if (task.dueDate != null)
        Pill(
          label: late > 0
              ? l10n.daysLate(late)
              : l10n.dueOn(
                  DateLabels.day(task.dueDate!, today, l10n, arabic: arabic),
                ),
          icon: late > 0 ? Icons.error_outline_rounded : Icons.flag_outlined,
          foreground: late > 0 ? colors.error : colors.warning,
          background: late > 0 ? colors.errorSubtle : colors.warningSubtle,
          dense: true,
        ),
      if (task.scheduledDate != null &&
          !DateX.isSameDay(task.scheduledDate!, task.dueDate ?? task.createdAt))
        Pill(
          label: l10n.scheduledFor(
            DateLabels.day(task.scheduledDate!, today, l10n, arabic: arabic),
          ),
          icon: Icons.event_outlined,
          foreground: colors.info,
          background: colors.infoSubtle,
          dense: true,
        ),
      if (task.hasChecklist)
        Pill(
          label: l10n.checklistProgress(
            task.checklistDone,
            task.checklist.length,
          ),
          icon: Icons.checklist_rounded,
          foreground: colors.textSecondary,
          background: colors.surfaceSubtle,
          dense: true,
        ),
      for (final tag in task.tags)
        Pill(
          label: '#$tag',
          foreground: colors.textSecondary,
          background: colors.surfaceSubtle,
          dense: true,
        ),
    ];

    if (meta.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: 7),
      child: Wrap(spacing: 6, runSpacing: 6, children: meta),
    );
  }
}
