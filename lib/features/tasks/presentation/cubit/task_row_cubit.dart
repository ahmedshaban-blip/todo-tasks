import 'package:flutter_bloc/flutter_bloc.dart';

/// Whether the pointer is over the task row, so it can show its hover state.
class TaskRowCubit extends Cubit<bool> {
  TaskRowCubit() : super(false);

  void enter() => emit(true);

  void leave() => emit(false);
}
