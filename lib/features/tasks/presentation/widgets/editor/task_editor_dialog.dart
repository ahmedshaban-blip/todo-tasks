import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/date_x.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/core/l10n/l10n.dart';
import 'package:todo_tasks/core/theme/app_colors.dart';
import 'package:todo_tasks/features/tasks/presentation/task_draft.dart';
import 'package:todo_tasks/core/widgets/dialog_frame.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/editor/editor_fields.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/editor/checklist_editor.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/editor/task_editor_fields.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/editor/task_editor_scheduling.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/editor/task_editor_footer.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/editor/editor_lists.dart';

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
  late DateTime? _scheduled;
  late DateTime? _due;
  late TaskStatus _status;
  late TaskPriority _priority;
  late List<String> _tags;
  late List<ChecklistItem> _checklist;
  String? _error;

  @override
  void initState() {
    super.initState();
    final task = widget.task;
    _title = TextEditingController(text: task?.title ?? '');
    _notes = TextEditingController(text: task?.notes ?? '');
    _scheduled = task?.scheduledDate ?? widget.initialScheduledDay;
    _due = task?.dueDate;
    _status = task?.status ?? TaskStatus.notStarted;
    _priority = task?.priority ?? TaskPriority.none;
    _tags = <String>[...?task?.tags];
    _checklist = <ChecklistItem>[...?task?.checklist];
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool due}) async {
    final initial = (due ? _due : _scheduled) ?? widget.today;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateX.addDays(widget.today, -3650),
      lastDate: DateX.addDays(widget.today, 3650),
      helpText: due ? context.l10n.dueDate : context.l10n.scheduledDay,
    );
    if (picked == null) return;
    setState(() {
      if (due) {
        _due = DateX.dateOnly(picked);
      } else {
        _scheduled = DateX.dateOnly(picked);
      }
    });
  }

  void _save() {
    // A title is one line even if it was typed or pasted across several.
    final title = _title.text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (title.isEmpty) {
      setState(() => _error = context.l10n.titleRequired);
      return;
    }
    Navigator.of(context).pop(
      TaskDraft(
        title: title,
        notes: _notes.text.trim(),
        scheduledDate: _scheduled,
        dueDate: _due,
        status: _status,
        priority: _priority,
        tags: _tags,
        checklist: _checklist,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
            error: _error,
            onSubmitted: _save,
            onTitleChanged: () {
              if (_error != null) setState(() => _error = null);
            },
          ),
          TaskEditorScheduling(
            scheduled: _scheduled,
            due: _due,
            today: widget.today,
            status: _status,
            priority: _priority,
            onPickDate: _pickDate,
            onClearScheduled: () => setState(() => _scheduled = null),
            onClearDue: () => setState(() => _due = null),
            onStatus: (status) => setState(() => _status = status),
            onPriority: (priority) => setState(() => _priority = priority),
          ),
          FieldLabel(l10n.tags),
          TagEditor(
            tags: _tags,
            onChanged: (tags) => setState(() => _tags = tags),
          ),
          const SizedBox(height: 18),
          FieldLabel(l10n.checklist),
          ChecklistEditor(
            items: _checklist,
            onChanged: (items) => setState(() => _checklist = items),
          ),
        ],
      ),
    );
  }
}
