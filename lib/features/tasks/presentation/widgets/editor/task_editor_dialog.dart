import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/date_x.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/core/l10n/l10n.dart';
import 'package:todo_tasks/core/theme/app_colors.dart';
import 'package:todo_tasks/features/tasks/presentation/date_labels.dart';
import 'package:todo_tasks/features/tasks/presentation/task_draft.dart';
import 'package:todo_tasks/core/widgets/dialog_frame.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/editor/editor_fields.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/editor/checklist_editor.dart';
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
    final colors = context.colors;
    final l10n = context.l10n;
    final editing = widget.task != null;
    final textTheme = Theme.of(context).textTheme;

    return DialogFrame(
      title: editing ? l10n.editTask : l10n.newTask,
      icon: editing ? Icons.edit_outlined : Icons.add_task,
      maxWidth: 580,
      footer: Row(
        children: <Widget>[
          const Spacer(),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.cancel),
          ),
          const SizedBox(width: 8),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colors.primary,
              foregroundColor: colors.onPrimary,
            ),
            onPressed: _save,
            child: Text(l10n.save),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TextField(
            controller: _title,
            autofocus: true,
            // A long title wraps here instead of scrolling out of sight.
            minLines: 1,
            maxLines: 4,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _save(),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            style: textTheme.bodyLarge,
            decoration: InputDecoration(
              labelText: l10n.taskTitle,
              hintText: l10n.titleHint,
              errorText: _error,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notes,
            minLines: 3,
            maxLines: 8,
            style: textTheme.bodyMedium,
            decoration: InputDecoration(
              labelText: l10n.taskNotes,
              hintText: l10n.notesHint,
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: <Widget>[
              Expanded(
                child: DateFieldButton(
                  label: l10n.scheduledDay,
                  value: _scheduled,
                  today: widget.today,
                  onPressed: () => _pickDate(due: false),
                  onClear: () => setState(() => _scheduled = null),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DateFieldButton(
                  label: l10n.dueDate,
                  value: _due,
                  today: widget.today,
                  onPressed: () => _pickDate(due: true),
                  onClear: () => setState(() => _due = null),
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
                    _Picker<TaskStatus>(
                      value: _status,
                      items: TaskStatus.values,
                      labelOf: (status) => DateLabels.status(status, l10n),
                      onChanged: (status) => setState(() => _status = status),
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
                    _Picker<TaskPriority>(
                      value: _priority,
                      items: TaskPriority.values,
                      labelOf: (priority) =>
                          DateLabels.priority(priority, l10n),
                      onChanged: (priority) =>
                          setState(() => _priority = priority),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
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

class _Picker<T> extends StatelessWidget {
  const _Picker({
    required this.value,
    required this.items,
    required this.labelOf,
    required this.onChanged,
  });

  final T value;
  final List<T> items;
  final String Function(T value) labelOf;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      height: 44,
      padding: const EdgeInsetsDirectional.only(start: 12, end: 8),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          isDense: true,
          borderRadius: BorderRadius.circular(10),
          dropdownColor: colors.surfaceRaised,
          style: Theme.of(context).textTheme.bodyMedium,
          icon: Icon(Icons.expand_more_rounded, size: 18, color: colors.textMuted),
          items: <DropdownMenuItem<T>>[
            for (final item in items)
              DropdownMenuItem<T>(
                value: item,
                child: Text(
                  labelOf(item),
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
          ],
          onChanged: (next) {
            if (next != null) onChanged(next);
          },
        ),
      ),
    );
  }
}
