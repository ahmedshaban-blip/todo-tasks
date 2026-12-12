import 'package:todo_tasks/features/sync/domain/entities/cloud_task.dart';

enum CloudErrorKind {
  /// No answer at all: no network, a refused connection, a timeout.
  offline,

  /// The server refused the credentials or the token.
  unauthorized,

  /// The server holds a newer copy of the task.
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

class CloudException implements Exception {
  const CloudException({
    required this.kind,
    required this.code,
    required this.message,
    this.status,
    this.serverTask,
  });

  final CloudErrorKind kind;

  /// The server's own error code, kept so the sign-in screen can tell a wrong
  /// password from a spent session.
  final String code;
  final String message;
  final int? status;

  /// The server's copy of a task that was refused.
  final CloudTask? serverTask;

  /// A token problem the refresh step can fix. A wrong password is not one.
  bool get isTokenProblem =>
      kind == CloudErrorKind.unauthorized &&
      const <String>{
        'missing_token',
        'token_expired',
        'invalid_token',
      }.contains(code);

  /// True when the session is over and only a new sign-in helps.
  bool get endsSession =>
      kind == CloudErrorKind.unauthorized && !isTokenProblem;

  @override
  String toString() =>
      'CloudException($code${status == null ? '' : ', $status'})';
}
