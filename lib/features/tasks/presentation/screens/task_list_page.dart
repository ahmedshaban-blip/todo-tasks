import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/domain/task_queries.dart';
import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/features/tasks/presentation/date_labels.dart';
import 'package:todo_tasks/features/tasks/presentation/task_action.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/day_header.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/task_row.dart';

class _HeaderItem {
  const _HeaderItem(this.day, this.count);

  final DateTime day;
  final int count;
}

/// The scrolling list of one view: day headings, rows, drag-to-another-day, and
/// the selection the keyboard moves through.
class TaskListPage extends StatefulWidget {
  const TaskListPage({
    super.key,
    required this.groups,
    required this.today,
    required this.selectedId,
    required this.onSelect,
    required this.onOpen,
    required this.onToggleDone,
    required this.onAction,
    required this.emptyState,
    required this.controller,
    this.onDropOnDay,
    this.showHeaders = true,
    this.draggable = false,
  });

  final List<TaskGroup> groups;
  final DateTime today;
  final String? selectedId;
  final void Function(Task task) onSelect;
  final void Function(Task task) onOpen;
  final void Function(Task task) onToggleDone;
  final void Function(Task task, TaskAction action) onAction;
  final void Function(DateTime day, String taskId)? onDropOnDay;
  final Widget emptyState;
  final ScrollController controller;
  final bool showHeaders;
  final bool draggable;

  @override
  State<TaskListPage> createState() => TaskListPageState();
}

class TaskListPageState extends State<TaskListPage> {
  final Map<String, GlobalKey> _rowKeys = <String, GlobalKey>{};

  /// Scrolls the selected row into view after the keyboard moved the selection.
  void scrollToTask(String id) {
    final target = _rowKeys[id]?.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      alignment: 0.35,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final arabic = context.isArabicInterface;

    final items = <Object>[];
    for (final group in widget.groups) {
      if (group.tasks.isEmpty) continue;
      final day = group.day;
      if (widget.showHeaders && day != null) {
        items.add(_HeaderItem(day, group.tasks.length));
      }
      items.addAll(group.tasks);
    }

    if (items.isEmpty) return widget.emptyState;

    return Scrollbar(
      controller: widget.controller,
      thumbVisibility: true,
      child: ListView.builder(
        controller: widget.controller,
        padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 16, 28),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[index];
          if (item is _HeaderItem) {
            final drop = widget.onDropOnDay;
            return DayHeader(
              label: DateLabels.heading(
                item.day,
                widget.today,
                l10n,
                arabic: arabic,
              ),
              count: item.count,
              showDropHint: drop != null,
              onAcceptDrop: drop == null
                  ? null
                  : (taskId) => drop(item.day, taskId),
            );
          }
          final task = item as Task;
          return TaskRow(
            key: _rowKeys.putIfAbsent(task.id, () => GlobalKey()),
            task: task,
            today: widget.today,
            selected: task.id == widget.selectedId,
            draggable: widget.draggable,
            onSelect: () => widget.onSelect(task),
            onOpen: () => widget.onOpen(task),
            onToggleDone: () => widget.onToggleDone(task),
            onAction: (action) => widget.onAction(task, action),
          );
        },
      ),
    );
  }
}
