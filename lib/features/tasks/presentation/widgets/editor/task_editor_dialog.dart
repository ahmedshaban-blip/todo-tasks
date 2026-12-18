import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/features/tasks/presentation/task_draft.dart';
import 'package:todo_tasks/shared/widgets/layouts/dialog_frame.dart';
import 'package:todo_tasks/shared/widgets/inputs/field_label.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/editor/checklist_editor.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/editor/smart_date_picker.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/editor/task_editor_fields.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/editor/task_editor_scheduling.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/editor/task_editor_footer.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/editor/editor_lists.dart';
import 'package:todo_tasks/features/tasks/presentation/cubit/task_editor_cubit.dart';

/// Opens the full editor for a new or existing task.
Future<TaskDraft?> showTaskEditor(
  BuildContext context, {
  required DateTime today,
  Task? task,
  DateTime? initialScheduledDay,
}) {
  return showDialog<TaskDraft>(
    context: context,
    builder: (context) => TaskEditorDialog(
      today: today,
      task: task,
      initialScheduledDay: initialScheduledDay,
    ),
  );
}

class TaskEditorDialog extends StatefulWidget {
  const TaskEditorDialog({
    super.key,
    required this.today,
    this.task,
    this.initialScheduledDay,
  });

  final DateTime today;
  final Task? task;
  final DateTime? initialScheduledDay;

  @override
  State<TaskEditorDialog> createState() => _TaskEditorDialogState();
}

class _TaskEditorDialogState extends State<TaskEditorDialog> {
  late final TextEditingController _title;
  late final TextEditingController _notes;
  late final TaskEditorCubit _cubit = TaskEditorCubit.forDraft(
    task: widget.task,
    initialScheduledDay: widget.initialScheduledDay,
  );

  @override
  void initState() {
    super.initState();
    final task = widget.task;
    _title = TextEditingController(text: task?.title ?? '');
    _notes = TextEditingController(text: task?.notes ?? '');
  }

  @override
  void dispose() {
    _cubit.close();
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool due}) async {
    final initial = due ? _cubit.state.due : _cubit.state.scheduled;
    final result = await showSmartDatePicker(
      context,
      today: widget.today,
      initialDate: initial,
      title: due ? context.l10n.dueDate : context.l10n.scheduledDay,
    );
    if (result == null) return;
    if (result.cleared) {
      if (due) {
        _cubit.clearDue();
      } else {
        _cubit.clearScheduled();
      }
      return;
    }
    final picked = result.date;
    if (picked == null) return;
    if (due) {
      _cubit.setDue(picked);
    } else {
      _cubit.setScheduled(picked);
    }
  }

  void _save() {
    final draft = _cubit.state;
    // A title is one line even if it was typed or pasted across several.
    final title = _title.text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (title.isEmpty) {
      _cubit.fail(context.l10n.titleRequired);
      return;
    }
    Navigator.of(context).pop(
      TaskDraft(
        title: title,
        notes: _notes.text.trim(),
        scheduledDate: draft.scheduled,
        dueDate: draft.due,
        status: draft.status,
        priority: draft.priority,
        tags: draft.tags,
        checklist: draft.checklist,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<TaskEditorCubit>.value(
      value: _cubit,
      child: BlocBuilder<TaskEditorCubit, TaskEditorState>(
        builder: (context, draft) {
          final l10n = context.l10n;
          final editing = widget.task != null;

          return DialogFrame(
            title: editing ? l10n.editTask : l10n.newTask,
            icon: editing ? Icons.edit_outlined : Icons.add_task,
            maxWidth: 580,
            footer: TaskEditorFooter(onSave: _save),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                TaskEditorFields(
                  title: _title,
                  notes: _notes,
                  error: draft.error,
                  onSubmitted: _save,
                  onTitleChanged: () {
                    if (draft.error != null) _cubit.clearError();
                  },
                ),
                TaskEditorScheduling(
                  scheduled: draft.scheduled,
                  due: draft.due,
                  today: widget.today,
                  status: draft.status,
                  priority: draft.priority,
                  onPickDate: _pickDate,
                  onClearScheduled: _cubit.clearScheduled,
                  onClearDue: _cubit.clearDue,
                  onStatus: _cubit.setStatus,
                  onPriority: _cubit.setPriority,
                ),
                FieldLabel(l10n.tags),
                TagEditor(tags: draft.tags, onChanged: _cubit.setTags),
                const SizedBox(height: 18),
                FieldLabel(l10n.checklist),
                ChecklistEditor(
                  items: draft.checklist,
                  onChanged: _cubit.setChecklist,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
