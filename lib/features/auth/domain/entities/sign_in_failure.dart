/// What the account service said, in the auth feature's own words.
///
/// The server's own code is kept: it is what decides which sentence the screen
/// shows, and it is the one thing the two layers agree on.
class SignInFailure implements Exception {
  const SignInFailure({
    required this.kind,
    required this.code,
    required this.message,
    this.status,
  });

  final SignInFailureKind kind;

  /// The server's code, such as `invalid_credentials` or `email_taken`.
  final String code;

  /// Safe to show: no host names, no tokens.
  final String message;

  final int? status;

  @override
  String toString() => 'SignInFailure($kind, $code)';
}

enum SignInFailureKind {
  /// No answer at all: no network, a refused connection, a timeout.
  offline,

  /// The credentials or the token were refused.
  unauthorized,

  /// The server holds something newer.
  conflict,

  /// The server would not accept what was sent.
  badRequest,

  notFound,

  /// The server answered, badly.
  server,

  /// No usable Worker address.
  misconfigured,

  unknown,
}
