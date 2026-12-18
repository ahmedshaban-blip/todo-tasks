import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/core/utils/arabic_text.dart';
import 'package:todo_tasks/shared/widgets/inputs/field_label.dart';
import 'package:todo_tasks/theme/extensions/app_theme_extension.dart';
import 'package:todo_tasks/theme/tokens/app_radius.dart';

/// The title and the notes, the two things a task is.
///
/// Both fields follow the direction of their own content so Arabic and English
/// read naturally regardless of the active interface language.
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

  TextDirection _directionFor(BuildContext context, String text) {
    if (text.trim().isEmpty) {
      return context.isArabicInterface
          ? TextDirection.rtl
          : TextDirection.ltr;
    }
    return ArabicText.directionOf(text);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        FieldLabel(l10n.taskTitle),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: title,
          builder: (context, value, _) => TextField(
            key: const Key('task-editor-title'),
            controller: title,
            autofocus: true,
            textDirection: _directionFor(context, value.text),
            // A long title wraps here instead of scrolling out of sight.
            minLines: 1,
            maxLines: 4,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => onSubmitted(),
            onChanged: (_) => onTitleChanged(),
            style: textTheme.titleMedium?.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
            decoration: InputDecoration(
              hintText: l10n.titleHint,
              errorText: error,
              filled: true,
              fillColor: colors.surface,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: AppRadius.controlRadius,
                borderSide: BorderSide(color: colors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: AppRadius.controlRadius,
                borderSide: BorderSide(color: colors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: AppRadius.controlRadius,
                borderSide: BorderSide(color: colors.accent, width: 1.4),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        FieldLabel(l10n.taskNotes),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: notes,
          builder: (context, value, _) => TextField(
            key: const Key('task-editor-notes'),
            controller: notes,
            textDirection: _directionFor(context, value.text),
            minLines: 3,
            maxLines: 10,
            style: textTheme.bodyMedium?.copyWith(
              color: colors.textPrimary,
              height: 1.45,
            ),
            decoration: InputDecoration(
              hintText: l10n.notesHint,
              filled: true,
              fillColor: colors.surfaceSubtle,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: AppRadius.controlRadius,
                borderSide: BorderSide(color: colors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: AppRadius.controlRadius,
                borderSide: BorderSide(color: colors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: AppRadius.controlRadius,
                borderSide: BorderSide(color: colors.accent, width: 1.4),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
