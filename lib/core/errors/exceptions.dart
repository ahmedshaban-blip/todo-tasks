/// An infrastructure problem, in the shape the layers above can translate.
///
/// Data sources throw these; repositories turn them into [Failure]s, which are
/// what the domain and the presentation layers ever see. An exception never
/// travels past the data layer.
class AppException implements Exception {
  const AppException(this.message, {this.cause});

  /// Safe to show a user: no host names, no tokens, no server stack.
  final String message;

  /// What was actually thrown, kept for a debug log and never rendered.
  final Object? cause;

  @override
  String toString() => '$runtimeType: $message';
}

/// No answer at all: no network, a refused connection, a broken handshake.
class NetworkException extends AppException {
  const NetworkException([super.message = 'No connection.']);
}

/// The server answered, and the answer was a failure.
class ServerException extends AppException {
  const ServerException(this.status, [String? message])
      : super(message ?? 'The server could not complete that.');

  final int status;
}

/// The server refused the credentials or the token.
class AuthenticationException extends AppException {
  const AuthenticationException([super.message = 'The sign-in was refused.']);
}

/// Signed in, but not allowed to do this.
class AuthorizationException extends AppException {
  const AuthorizationException([super.message = 'That is not allowed.']);
}

/// What was sent did not pass validation.
class ValidationException extends AppException {
  const ValidationException([super.message = 'That is not valid.']);
}

/// Reading or writing local storage failed.
class CacheException extends AppException {
  const CacheException([super.message = 'The local copy could not be read.']);
}

/// The other side took too long.
class RequestTimeoutException extends AppException {
  const RequestTimeoutException([super.message = 'The server took too long.']);
}

/// Anything unclassified. The message stays generic on purpose.
class UnexpectedException extends AppException {
  const UnexpectedException([super.message = 'Something went wrong.']);
}
