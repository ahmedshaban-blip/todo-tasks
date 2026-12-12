import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/shared/widgets/inputs/field_label.dart';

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
        FieldLabel(l10n.taskTitle),
        TextField(
          key: const Key('task-editor-title'),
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
            hintText: l10n.titleHint,
            errorText: error,
          ),
        ),
        const SizedBox(height: 12),
        FieldLabel(l10n.taskNotes),
        TextField(
          key: const Key('task-editor-notes'),
          controller: notes,
          minLines: 3,
          maxLines: 8,
          style: textTheme.bodyMedium,
          decoration: InputDecoration(hintText: l10n.notesHint),
        ),
      ],
    );
  }
}
