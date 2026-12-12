import 'package:flutter_bloc/flutter_bloc.dart';

/// Which row of the command palette is selected. The list itself stays in the
/// widget; only the highlighted row lives here, so arrow keys, typing and the
/// pointer all move one piece of state.
class CommandPaletteCubit extends Cubit<int> {
  CommandPaletteCubit() : super(0);

  void reset() => emit(0);

  void select(int index) => emit(index);

  void down(int count) => emit(count == 0 ? 0 : (state + 1) % count);

  void up(int count) => emit(count == 0 ? 0 : (state - 1 + count) % count);
}
