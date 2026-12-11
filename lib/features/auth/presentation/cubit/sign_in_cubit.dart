import 'package:flutter_bloc/flutter_bloc.dart';

/// The sign-in page's own state: which mode it is in, whether a request is in
/// flight, whether the password is visible, and the last message to show.
class SignInState {
  const SignInState({
    this.registering = false,
    this.busy = false,
    this.showPassword = false,
    this.error,
  });

  final bool registering;
  final bool busy;
  final bool showPassword;
  final String? error;

  SignInState copyWith({
    bool? registering,
    bool? busy,
    bool? showPassword,
    String? error,
    bool clearError = false,
  }) => SignInState(
    registering: registering ?? this.registering,
    busy: busy ?? this.busy,
    showPassword: showPassword ?? this.showPassword,
    error: clearError ? null : (error ?? this.error),
  );
}

class SignInCubit extends Cubit<SignInState> {
  SignInCubit({bool registering = false})
    : super(SignInState(registering: registering));

  void failed(String message) => emit(state.copyWith(error: message));

  void started() => emit(state.copyWith(busy: true, clearError: true));

  void stopped(String? message) => emit(
    state.copyWith(busy: false, error: message, clearError: message == null),
  );

  void switchedMode() =>
      emit(state.copyWith(registering: !state.registering, clearError: true));

  void togglePassword() =>
      emit(state.copyWith(showPassword: !state.showPassword));
}
