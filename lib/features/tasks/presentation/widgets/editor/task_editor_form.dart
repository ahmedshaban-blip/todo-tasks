import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/features/reminders/reminders_public.dart';
import 'package:todo_tasks/features/tasks/presentation/cubit/task_editor_cubit.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/editor/checklist_editor.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/editor/editor_lists.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/editor/task_editor_fields.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/editor/task_editor_reminder_field.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/editor/task_editor_repeat.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/editor/task_editor_scheduling.dart';
import 'package:todo_tasks/shared/widgets/inputs/field_label.dart';

/// Everything the editor shows, in the order it is read: the task, the day it
/// is planned for, when to be reminded, how often it comes back, then the tags
/// and the checklist.
///
/// It reads the draft's cubit from the tree rather than taking twelve
/// callbacks, so the dialog above it stays a dialog.
class TaskEditorForm extends StatelessWidget {
  const TaskEditorForm({
    super.key,
    required this.title,
    required this.notes,
    required this.draft,
    required this.today,
    required this.reminders,
    required this.onSave,
    required this.onTitleChanged,
    required this.onPickDate,
  });

  final TextEditingController title;
  final TextEditingController notes;
  final TaskEditorState draft;
  final DateTime today;
  final ReminderService? reminders;
  final VoidCallback onSave;
  final VoidCallback onTitleChanged;
  final Future<void> Function({required bool due}) onPickDate;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<TaskEditorCubit>();
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TaskEditorFields(
          title: title,
          notes: notes,
          error: draft.error,
          onSubmitted: onSave,
          onTitleChanged: onTitleChanged,
        ),
        TaskEditorScheduling(
          scheduled: draft.scheduled,
          due: draft.due,
          today: today,
          status: draft.status,
          priority: draft.priority,
          onPickDate: onPickDate,
          onClearScheduled: cubit.clearScheduled,
          onClearDue: cubit.clearDue,
          onStatus: cubit.setStatus,
          onPriority: cubit.setPriority,
        ),
        TaskEditorReminderField(
          reminder: draft.reminderAt?.toLocal(),
          today: today,
          scheduledDay: draft.scheduled,
          service: reminders,
          onChanged: cubit.setReminder,
        ),
        const SizedBox(height: 18),
        TaskEditorRepeat(
          recurrence: draft.recurrence,
          hasDay: draft.scheduled != null,
          onChanged: cubit.setRecurrence,
        ),
        const SizedBox(height: 18),
        FieldLabel(l10n.tags),
        TagEditor(tags: draft.tags, onChanged: cubit.setTags),
        const SizedBox(height: 18),
        FieldLabel(l10n.checklist),
        ChecklistEditor(items: draft.checklist, onChanged: cubit.setChecklist),
      ],
    );
  }
}
