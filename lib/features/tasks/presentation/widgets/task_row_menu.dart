import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/features/tasks/presentation/task_action.dart';
import 'package:todo_tasks/theme/extensions/app_theme_extension.dart';

class TaskRowMenu extends StatelessWidget {
  const TaskRowMenu({
    super.key,
    required this.task,
    required this.onAction,
    this.touch = false,
  });

  final Task task;
  final void Function(TaskAction action) onAction;
  final bool touch;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;

    PopupMenuItem<TaskAction> item(
      TaskAction action,
      IconData icon,
      String label, {
      Color? color,
    }) {
      return PopupMenuItem<TaskAction>(
        value: action,
        height: 38,
        child: Row(
          children: <Widget>[
            Icon(icon, size: 17, color: color ?? colors.textSecondary),
            const SizedBox(width: 10),
            Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: color ?? colors.textPrimary),
            ),
          ],
        ),
      );
    }

    return Tooltip(
      message: l10n.moreActions,
      child: PopupMenuButton<TaskAction>(
        tooltip: '',
        icon: Icon(
          Icons.more_horiz,
          color: colors.textSecondary,
          size: touch ? 22 : 18,
        ),
        padding: touch ? const EdgeInsets.all(11) : EdgeInsets.zero,
        splashRadius: touch ? 22 : 18,
        onSelected: onAction,
        itemBuilder: (context) => <PopupMenuEntry<TaskAction>>[
          item(TaskAction.edit, Icons.edit_outlined, l10n.edit),
          if (!task.isArchived) ...<PopupMenuEntry<TaskAction>>[
            if (task.status != TaskStatus.inProgress)
              item(
                TaskAction.startProgress,
                Icons.timelapse_rounded,
                l10n.markInProgress,
              ),
            if (task.status != TaskStatus.done)
              item(
                TaskAction.markDone,
                Icons.check_circle_outline,
                l10n.markDone,
              ),
            if (task.status != TaskStatus.cancelled)
              item(
                TaskAction.markCancelled,
                Icons.block_rounded,
                l10n.markCancelled,
              ),
            if (task.status != TaskStatus.notStarted)
              item(
                TaskAction.markNotStarted,
                Icons.radio_button_unchecked,
                l10n.markNotStarted,
              ),
            const PopupMenuDivider(),
            item(
              TaskAction.moveToToday,
              Icons.today_outlined,
              l10n.moveToToday,
            ),
            item(
              TaskAction.moveToTomorrow,
              Icons.event_available_outlined,
              l10n.moveToTomorrow,
            ),
            item(
              TaskAction.pickDate,
              Icons.calendar_month_outlined,
              l10n.pickDate,
            ),
            const PopupMenuDivider(),
            item(TaskAction.archive, Icons.archive_outlined, l10n.archive),
          ],
          if (task.isArchived)
            item(
              TaskAction.unarchive,
              Icons.unarchive_outlined,
              l10n.unarchive,
            ),
          item(
            TaskAction.delete,
            Icons.delete_outline,
            l10n.delete,
            color: colors.error,
          ),
        ],
      ),
    );
  }
}
