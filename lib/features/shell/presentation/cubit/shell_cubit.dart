import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:todo_tasks/features/tasks/domain/task_view.dart';

/// What the shell itself holds: which view is open, what is typed into search,
/// and which task is selected. The tasks themselves live in TasksCubit.
class ShellState {
  const ShellState({
    this.view = TaskView.today,
    this.query = '',
    this.selectedId,
  });

  final TaskView view;
  final String query;
  final String? selectedId;

  ShellState copyWith({
    TaskView? view,
    String? query,
    String? selectedId,
    bool clearSelection = false,
  }) => ShellState(
    view: view ?? this.view,
    query: query ?? this.query,
    selectedId: clearSelection ? null : (selectedId ?? this.selectedId),
  );
}

class ShellCubit extends Cubit<ShellState> {
  ShellCubit() : super(const ShellState());

  void setView(TaskView view) => emit(state.copyWith(view: view));

  void setQuery(String query) => emit(state.copyWith(query: query));

  void select(String? id) => emit(
    id == null
        ? state.copyWith(clearSelection: true)
        : state.copyWith(selectedId: id),
  );

  void clearSearch() => emit(state.copyWith(query: ''));
}
