import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/domain/task_queries.dart';
import 'package:todo_tasks/features/tasks/presentation/task_action.dart';
import 'package:todo_tasks/shared/widgets/inputs/bidi_text.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/status_circle.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/task_drag_feedback.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/task_row_menu.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/task_row_meta.dart';
import 'package:todo_tasks/features/tasks/presentation/cubit/task_row_cubit.dart';
import 'package:todo_tasks/theme/tokens/app_radius.dart';
import 'package:todo_tasks/theme/tokens/app_sizes.dart';
import 'package:todo_tasks/theme/extensions/app_theme_extension.dart';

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
  late final TaskRowCubit _hoveringCubit = TaskRowCubit();

  @override
  void dispose() {
    _hoveringCubit.close();
    super.dispose();
  }

  TaskAction _statusToAction(TaskStatus status) => switch (status) {
    TaskStatus.notStarted => TaskAction.markNotStarted,
    TaskStatus.inProgress => TaskAction.startProgress,
    TaskStatus.done => TaskAction.markDone,
    TaskStatus.cancelled => TaskAction.markCancelled,
  };

  @override
  Widget build(BuildContext context) {
    return BlocProvider<TaskRowCubit>.value(
      value: _hoveringCubit,
      child: BlocBuilder<TaskRowCubit, bool>(
        builder: (context, hovering) {
          final hovered = hovering;

          final colors = context.colors;
          // A narrow window is a phone, so the row is driven by a finger: targets
          // grow and the actions stop depending on hover to be discoverable.
          final touch =
              MediaQuery.sizeOf(context).width < AppSizes.compactBreakpoint;
          final task = widget.task;
          final late = TaskQueries.daysLate(task, widget.today);
          final finished = task.isFinished;

          final row = MouseRegion(
            onEnter: (_) => _hoveringCubit.enter(),
            onExit: (_) => _hoveringCubit.leave(),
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
                      : hovered
                      ? colors.hover
                      : colors.surface,
                  borderRadius: AppRadius.cardRadius,
                  border: Border.all(
                    color: widget.selected
                        ? colors.focusRing.withValues(alpha: 0.65)
                        : hovered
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
                      onStatusSelected: task.isArchived
                          ? null
                          : (status) {
                              widget.onSelect();
                              widget.onAction(_statusToAction(status));
                            },
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          BidiText(
                            task.title,
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(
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
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: colors.textMuted),
                              ),
                            ),
                          TaskRowMeta(task: task, today: widget.today),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    TaskRowMenu(
                      task: task,
                      onAction: widget.onAction,
                      touch: touch,
                    ),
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
              child: TaskDragFeedback(title: task.title),
            ),
            childWhenDragging: Opacity(opacity: 0.35, child: row),
            child: row,
          );
        },
      ),
    );
  }
}
