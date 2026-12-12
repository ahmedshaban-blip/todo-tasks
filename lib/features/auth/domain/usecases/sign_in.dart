import 'package:todo_tasks/features/auth/domain/entities/sign_in_failure.dart';
import 'package:todo_tasks/features/auth/domain/repositories/auth_gateway.dart';

/// What was wrong with an attempt, before it ever left the app.
enum SignInProblem {
  /// Not an address at all.
  emailLooksWrong,

  /// Too short to be allowed.
  passwordTooShort,
}

/// The result of one attempt: it worked, the input was wrong, or the service
/// said no and said why.
class SignInOutcome {
  const SignInOutcome.ok()
      : problem = null,
        failure = null;

  const SignInOutcome.invalid(this.problem) : failure = null;

  const SignInOutcome.refused(this.failure) : problem = null;

  final SignInProblem? problem;
  final SignInFailure? failure;

  bool get isOk => problem == null && failure == null;
}

/// Signing in, and making an account.
///
/// The rules the server applies are checked here first, so a typo does not need
/// a round trip to be told about. The server is still the one that decides, and
/// what it says arrives as a [SignInFailure], never as a raw exception.
class SignIn {
  const SignIn(this._gateway);

  final AuthGateway _gateway;

  /// The address and password rules, as the server applies them.
  static SignInProblem? validate({
    required String email,
    required String password,
  }) {
    if (!email.contains('@') || !email.contains('.')) {
      return SignInProblem.emailLooksWrong;
    }
    if (password.length < 8) return SignInProblem.passwordTooShort;
    return null;
  }

  Future<SignInOutcome> call({
    required String email,
    required String password,
    required bool registering,
  }) async {
    final problem = validate(email: email, password: password);
    if (problem != null) return SignInOutcome.invalid(problem);

    try {
      if (registering) {
        await _gateway.register(email: email, password: password);
      } else {
        await _gateway.signIn(email: email, password: password);
      }
      return const SignInOutcome.ok();
    } on SignInFailure catch (failure) {
      return SignInOutcome.refused(failure);
    } on Object {
      return const SignInOutcome.refused(
        SignInFailure(
          kind: SignInFailureKind.unknown,
          code: 'unknown',
          message: 'Something went wrong.',
        ),
      );
    }
  }
}
