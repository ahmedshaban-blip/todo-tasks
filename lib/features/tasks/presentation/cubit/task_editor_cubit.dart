import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:todo_tasks/features/tasks/domain/entities/task.dart';

/// The task editor's draft: the values that are not text controllers. The
/// title and notes stay in the widget, because they belong to their fields.
class TaskEditorState {
  const TaskEditorState({
    this.scheduled,
    this.due,
    this.status = TaskStatus.notStarted,
    this.priority = TaskPriority.none,
    this.tags = const <String>[],
    this.checklist = const <ChecklistItem>[],
    this.reminderAt,
    this.recurrence = Recurrence.none,
    this.error,
  });

  final DateTime? scheduled;
  final DateTime? due;
  final TaskStatus status;
  final TaskPriority priority;
  final List<String> tags;
  final List<ChecklistItem> checklist;

  /// The reminder as an instant in UTC, or null for none.
  final DateTime? reminderAt;

  /// How often the task comes back.
  final Recurrence recurrence;

  final String? error;

  TaskEditorState copyWith({
    DateTime? scheduled,
    DateTime? due,
    TaskStatus? status,
    TaskPriority? priority,
    List<String>? tags,
    List<ChecklistItem>? checklist,
    DateTime? reminderAt,
    Recurrence? recurrence,
    String? error,
    bool clearScheduled = false,
    bool clearDue = false,
    bool clearReminder = false,
    bool clearError = false,
  }) => TaskEditorState(
    scheduled: clearScheduled ? null : (scheduled ?? this.scheduled),
    due: clearDue ? null : (due ?? this.due),
    status: status ?? this.status,
    priority: priority ?? this.priority,
    tags: tags ?? this.tags,
    checklist: checklist ?? this.checklist,
    reminderAt: clearReminder ? null : (reminderAt ?? this.reminderAt),
    recurrence: recurrence ?? this.recurrence,
    error: clearError ? null : (error ?? this.error),
  );
}

class TaskEditorCubit extends Cubit<TaskEditorState> {
  TaskEditorCubit(super.initial);

  factory TaskEditorCubit.forDraft({
    Task? task,
    DateTime? initialScheduledDay,
  }) => TaskEditorCubit(
    TaskEditorState(
      scheduled: task?.scheduledDate ?? initialScheduledDay,
      due: task?.dueDate,
      status: task?.status ?? TaskStatus.notStarted,
      priority: task?.priority ?? TaskPriority.none,
      tags: <String>[...?task?.tags],
      checklist: <ChecklistItem>[...?task?.checklist],
      reminderAt: task?.reminderAt,
      recurrence: task?.recurrence ?? Recurrence.none,
    ),
  );

  void setScheduled(DateTime day) => emit(state.copyWith(scheduled: day));

  void setDue(DateTime day) => emit(state.copyWith(due: day));

  void clearScheduled() => emit(state.copyWith(clearScheduled: true));

  void clearDue() => emit(state.copyWith(clearDue: true));

  void setStatus(TaskStatus status) => emit(state.copyWith(status: status));

  void setPriority(TaskPriority priority) =>
      emit(state.copyWith(priority: priority));

  void setTags(List<String> tags) => emit(state.copyWith(tags: tags));

  void setChecklist(List<ChecklistItem> items) =>
      emit(state.copyWith(checklist: items));

  /// [at] is a local instant from the picker; it is stored in UTC so the same
  /// reminder fires at the same moment wherever the file is read.
  void setReminder(DateTime? at) => emit(
    at == null
        ? state.copyWith(clearReminder: true)
        : state.copyWith(reminderAt: at.toUtc()),
  );

  void setRecurrence(Recurrence recurrence) =>
      emit(state.copyWith(recurrence: recurrence));

  void fail(String message) => emit(state.copyWith(error: message));

  void clearError() => emit(state.copyWith(clearError: true));
}
