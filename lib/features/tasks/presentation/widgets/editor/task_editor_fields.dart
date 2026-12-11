import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/l10n/l10n.dart';

/// The title and the notes, the two things a task is.
class TaskEditorFields extends StatelessWidget {
  const TaskEditorFields({
    super.key,
    required this.title,
    required this.notes,
    required this.error,
    required this.onSubmitted,
    required this.onTitleChanged,
  });

  final TextEditingController title;
  final TextEditingController notes;
  final String? error;
  final VoidCallback onSubmitted;
  final VoidCallback onTitleChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
TextField(
  controller: title,
  autofocus: true,
  // A long title wraps here instead of scrolling out of sight.
  minLines: 1,
  maxLines: 4,
  textInputAction: TextInputAction.done,
  onSubmitted: (_) => onSubmitted(),
  onChanged: (_) {
    onTitleChanged();
  },
  style: textTheme.bodyLarge,
  decoration: InputDecoration(
    labelText: l10n.taskTitle,
    hintText: l10n.titleHint,
    errorText: error,
  ),
),
const SizedBox(height: 12),
TextField(
  controller: notes,
  minLines: 3,
  maxLines: 8,
  style: textTheme.bodyMedium,
  decoration: InputDecoration(
    labelText: l10n.taskNotes,
    hintText: l10n.notesHint,
    alignLabelWithHint: true,
  ),
),
      ],
    );
  }
}
