import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/domain/task_reminder.dart';
import 'package:todo_tasks/features/tasks/presentation/cubit/task_editor_cubit.dart';
import 'package:todo_tasks/features/tasks/presentation/task_draft.dart';

/// What the editor writes down, from what is on screen.
///
/// The reminder goes out twice on purpose: as the instant the device will use,
/// and as its distance from the task's own day. The second one is what keeps
/// "the evening before at 20:00" attached to the right evening when a repeating
/// task moves to its next occurrence.
TaskDraft? draftFromEditor({
  required String rawTitle,
  required String rawNotes,
  required TaskEditorState state,
}) {
  // A title is one line even if it was typed or pasted across several.
  final title = rawTitle.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (title.isEmpty) return null;
  final scheduled = state.scheduled;
  final reminderAt = state.reminderAt;
  return TaskDraft(
    title: title,
    notes: rawNotes.trim(),
    scheduledDate: scheduled,
    dueDate: state.due,
    status: state.status,
    priority: state.priority,
    tags: state.tags,
    checklist: state.checklist,
    reminderAt: reminderAt,
    reminderOffsetMinutes: reminderAt == null || scheduled == null
        ? null
        : reminderOffsetMinutes(
            scheduledDay: scheduled,
            instant: reminderAt.toLocal(),
          ),
    recurrence: scheduled == null ? Recurrence.none : state.recurrence,
  );
}
