import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/domain/repositories/tasks_repository.dart';
import 'package:todo_tasks/features/tasks/domain/task_queries.dart';
import 'package:todo_tasks/features/tasks/presentation/cubit/tasks_state.dart';

/// The screens' window onto the tasks.
///
/// It owns the state and the repository does the writing: the cubit listens to
/// the repository's changes and re-emits them as one [TasksState], so a screen
/// rebuilds from a single value instead of from a listener callback that reads
/// six getters.
class TasksCubit extends Cubit<TasksState> {
  TasksCubit(this.repository) : super(const TasksLoading()) {
    _changes = repository.changes.listen((_) => _refresh());
    _refresh();
  }

  final TasksRepository repository;

  late final StreamSubscription<void> _changes;

  /// The current rows. Empty until the first state arrives, which is what the
  /// loading state means.
  List<Task> get tasks => switch (state) {
        TasksReady(:final tasks) => tasks,
        _ => const <Task>[],
      };

  DateTime get today => switch (state) {
        TasksReady(:final today) => today,
        _ => repository.today,
      };

  bool get canUndo => switch (state) {
        TasksReady(:final canUndo) => canUndo,
        _ => false,
      };

  ViewCounts get counts => switch (state) {
        TasksReady(:final counts) => counts,
        _ => repository.counts,
      };

  String? get lastError => switch (state) {
        TasksReady(:final lastError) => lastError,
        _ => null,
      };

  String? get startupNotice => switch (state) {
        TasksReady(:final startupNotice) => startupNotice,
        _ => null,
      };

  Task? byId(String id) {
    for (final task in tasks) {
      if (task.id == id) return task;
    }
    return null;
  }

  void _refresh() {
    if (isClosed) return;
    emit(TasksReady(
      tasks: repository.tasks,
      counts: repository.counts,
      canUndo: repository.canUndo,
      today: repository.today,
      lastError: repository.lastError,
      startupNotice: repository.startupNotice,
    ));
  }

  @override
  Future<void> close() {
    return _changes.cancel().then((_) => super.close());
  }
}
