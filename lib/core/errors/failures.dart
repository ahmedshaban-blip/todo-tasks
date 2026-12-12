import 'package:todo_tasks/core/errors/exceptions.dart';

/// What went wrong, in the terms the app can act on.
///
/// Every failure carries a message that is safe to show and, where it matters,
/// the detail a caller needs to decide: the status code, the field, whether
/// retrying can help.
sealed class Failure {
  const Failure(this.message);

  final String message;
}

/// No answer at all: no network, a refused connection, a broken handshake.
final class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'No connection.']);
}

/// The server answered, and the answer was a failure.
final class ServerFailure extends Failure {
  const ServerFailure(this.status, [String? message])
    : super(message ?? 'The server could not complete that.');

  final int status;
}

/// The credentials or the token were refused.
final class AuthenticationFailure extends Failure {
  const AuthenticationFailure([super.message = 'The sign-in was refused.']);
}

/// Signed in, but not allowed to do this.
final class AuthorizationFailure extends Failure {
  const AuthorizationFailure([super.message = 'That is not allowed.']);
}

/// What was sent did not pass validation.
final class ValidationFailure extends Failure {
  const ValidationFailure([super.message = 'That is not valid.']);
}

/// Reading or writing local storage failed.
final class CacheFailure extends Failure {
  const CacheFailure([super.message = 'The local copy could not be read.']);
}

/// The other side took too long.
final class TimeoutFailure extends Failure {
  const TimeoutFailure([super.message = 'The server took too long.']);
}

/// Anything unclassified. The message stays generic on purpose.
final class UnexpectedFailure extends Failure {
  const UnexpectedFailure([super.message = 'Something went wrong.']);
}

/// Turns whatever a data source threw into the one vocabulary above.
Failure failureFrom(Object error) {
  if (error is Failure) return error;
  if (error is AuthenticationException) {
    return AuthenticationFailure(error.message);
  }
  if (error is AuthorizationException) {
    return AuthorizationFailure(error.message);
  }
  if (error is ValidationException) {
    return ValidationFailure(error.message);
  }
  if (error is RequestTimeoutException) return TimeoutFailure(error.message);
  if (error is NetworkException) return NetworkFailure(error.message);
  if (error is CacheException) return CacheFailure(error.message);
  if (error is ServerException) {
    return ServerFailure(error.status, error.message);
  }
  if (error is AppException) return UnexpectedFailure(error.message);
  return const UnexpectedFailure();
}
