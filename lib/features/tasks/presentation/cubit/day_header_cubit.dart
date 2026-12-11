import 'package:flutter_bloc/flutter_bloc.dart';

/// Whether the pointer is over the day header, so it can show its hover state.
class DayHeaderCubit extends Cubit<bool> {
  DayHeaderCubit() : super(false);

  void enter() => emit(true);

  void leave() => emit(false);
}
