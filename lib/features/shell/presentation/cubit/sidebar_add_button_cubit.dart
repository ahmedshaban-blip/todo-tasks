import 'package:flutter_bloc/flutter_bloc.dart';

/// The add button's own state: hovered, and pressed while the finger is down.
class SidebarAddButtonState {
  const SidebarAddButtonState({this.hovering = false, this.pressed = false});

  final bool hovering;
  final bool pressed;

  SidebarAddButtonState copyWith({bool? hovering, bool? pressed}) =>
      SidebarAddButtonState(
        hovering: hovering ?? this.hovering,
        pressed: pressed ?? this.pressed,
      );
}

class SidebarAddButtonCubit extends Cubit<SidebarAddButtonState> {
  SidebarAddButtonCubit() : super(const SidebarAddButtonState());

  void enter() => emit(state.copyWith(hovering: true));

  void leave() => emit(state.copyWith(hovering: false));

  void press(bool value) => emit(state.copyWith(pressed: value));
}
