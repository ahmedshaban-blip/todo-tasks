import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/presentation/date_labels.dart';
import 'package:todo_tasks/shared/widgets/inputs/field_label.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/editor/editor_picker.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/editor/date_field_button.dart';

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
                onClear: () => onClearScheduled(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DateFieldButton(
                label: l10n.dueDate,
                value: due,
                today: today,
                onPressed: () => onPickDate(due: true),
                onClear: () => onClearDue(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  FieldLabel(l10n.status),
                  EditorPicker<TaskStatus>(
                    value: status,
                    items: TaskStatus.values,
                    labelOf: (status) => DateLabels.status(status, l10n),
                    onChanged: (status) => onStatus(status),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  FieldLabel(l10n.priority),
                  EditorPicker<TaskPriority>(
                    value: priority,
                    items: TaskPriority.values,
                    labelOf: (priority) => DateLabels.priority(priority, l10n),
                    onChanged: (priority) => onPriority(priority),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
      ],
    );
  }
}
