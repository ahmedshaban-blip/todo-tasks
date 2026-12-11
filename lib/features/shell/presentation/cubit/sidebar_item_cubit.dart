import 'package:flutter_bloc/flutter_bloc.dart';

/// Whether the pointer is over the sidebar item, so it can show its hover state.
class SidebarItemCubit extends Cubit<bool> {
  SidebarItemCubit() : super(false);

  void enter() => emit(true);

  void leave() => emit(false);
}
