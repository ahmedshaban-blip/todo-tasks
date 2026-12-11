import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/date_x.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/domain/task_queries.dart';
import 'package:todo_tasks/core/l10n/l10n.dart';
import 'package:todo_tasks/core/theme/app_colors.dart';
import 'package:todo_tasks/features/tasks/presentation/date_labels.dart';
import 'package:todo_tasks/features/tasks/presentation/task_action.dart';
import 'package:todo_tasks/core/widgets/bidi_text.dart';
import 'package:todo_tasks/core/widgets/pills.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/status_circle.dart';

class TaskRow extends StatefulWidget {
  const TaskRow({
    super.key,
    required this.task,
    required this.today,
    required this.selected,
    required this.onSelect,
    required this.onToggleDone,
    required this.onOpen,
    required this.onAction,
    this.draggable = false,
  });

  final Task task;
  final DateTime today;
  final bool selected;
  final VoidCallback onSelect;
  final VoidCallback onToggleDone;
  final VoidCallback onOpen;
  final void Function(TaskAction action) onAction;
  final bool draggable;

  @override
  State<TaskRow> createState() => _TaskRowState();
}

class _TaskRowState extends State<TaskRow> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // A narrow window is a phone, so the row is driven by a finger: targets
    // grow and the actions stop depending on hover to be discoverable.
    final touch = MediaQuery.sizeOf(context).width < 720;
    final l10n = context.l10n;
    final arabic = context.isArabicInterface;
    final task = widget.task;
    final late = TaskQueries.daysLate(task, widget.today);
    final finished = task.isFinished;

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
                  DateLabels.day(task.dueDate!, widget.today, l10n,
                      arabic: arabic),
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
            DateLabels.day(task.scheduledDate!, widget.today, l10n,
                arabic: arabic),
          ),
          icon: Icons.event_outlined,
          foreground: colors.info,
          background: colors.infoSubtle,
          dense: true,
        ),
      if (task.hasChecklist)
        Pill(
          label: l10n.checklistProgress(task.checklistDone, task.checklist.length),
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

    final row = MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        // One click opens the task: a long title and its notes are then shown
        // in full instead of being read off a narrow row.
        onTap: () {
          widget.onSelect();
          widget.onOpen();
        },
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          margin: const EdgeInsetsDirectional.only(bottom: 4),
          padding: const EdgeInsetsDirectional.fromSTEB(8, 10, 8, 10),
          decoration: BoxDecoration(
            color: widget.selected
                ? colors.selected
                : _hovering
                    ? colors.hover
                    : colors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: widget.selected
                  ? colors.focusRing.withValues(alpha: 0.65)
                  : _hovering
                      ? colors.border
                      : Colors.transparent,
              width: widget.selected ? 1.4 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              StatusCircle(
                task: task,
                isOverdue: late > 0,
                hitSize: touch ? 44 : null,
                onTap: () {
                  widget.onSelect();
                  widget.onToggleDone();
                },
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    BidiText(
                      task.title,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w500,
                            color: finished
                                ? colors.textMuted
                                : colors.textPrimary,
                            decoration: finished
                                ? TextDecoration.lineThrough
                                : TextDecoration.none,
                            decorationColor: colors.textMuted,
                          ),
                    ),
                    if (task.notes.trim().isNotEmpty)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(top: 3),
                        child: BidiText(
                          task.notes.trim().replaceAll('\n', ' '),
                          maxLines: 1,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: colors.textMuted),
                        ),
                      ),
                    if (meta.isNotEmpty)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(top: 7),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: meta,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              _RowMenu(task: task, onAction: widget.onAction, touch: touch),
            ],
          ),
        ),
      ),
    );

    if (!widget.draggable) return row;

    return Draggable<String>(
      data: task.id,
      feedback: Material(
        color: Colors.transparent,
        child: _DragFeedback(title: task.title),
      ),
      childWhenDragging: Opacity(opacity: 0.35, child: row),
      child: row,
    );
  }
}

class _DragFeedback extends StatelessWidget {
  const _DragFeedback({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      constraints: const BoxConstraints(maxWidth: 320),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: colors.surfaceRaised,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.accent),
        boxShadow: <BoxShadow>[
          BoxShadow(color: colors.shadow, blurRadius: 16, offset: const Offset(0, 6)),
        ],
      ),
      child: BidiText(
        title,
        maxLines: 1,
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    );
  }
}

class _RowMenu extends StatelessWidget {
  const _RowMenu({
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
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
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
              item(TaskAction.startProgress, Icons.timelapse_rounded,
                  l10n.markInProgress),
            if (task.status != TaskStatus.done)
              item(TaskAction.markDone, Icons.check_circle_outline, l10n.markDone),
            if (task.status != TaskStatus.cancelled)
              item(TaskAction.markCancelled, Icons.block_rounded,
                  l10n.markCancelled),
            if (task.status != TaskStatus.notStarted)
              item(TaskAction.markNotStarted, Icons.radio_button_unchecked,
                  l10n.markNotStarted),
            const PopupMenuDivider(),
            item(TaskAction.moveToToday, Icons.today_outlined, l10n.moveToToday),
            item(TaskAction.moveToTomorrow, Icons.event_available_outlined,
                l10n.moveToTomorrow),
            item(TaskAction.pickDate, Icons.calendar_month_outlined,
                l10n.pickDate),
            const PopupMenuDivider(),
            item(TaskAction.archive, Icons.archive_outlined, l10n.archive),
          ],
          if (task.isArchived)
            item(TaskAction.unarchive, Icons.unarchive_outlined, l10n.unarchive),
          item(TaskAction.delete, Icons.delete_outline, l10n.delete,
              color: colors.error),
        ],
      ),
    );
  }
}
