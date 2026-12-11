import 'package:flutter/foundation.dart';

import 'package:todo_tasks/features/tasks/domain/entities/task.dart';

/// The account as the API describes it.
@immutable
class CloudUser {
  const CloudUser({required this.id, required this.email, this.createdAt});

  final String id;
  final String email;
  final DateTime? createdAt;

  factory CloudUser.fromJson(Map<String, Object?> json) => CloudUser(
        id: (json['id'] as String?) ?? '',
        email: (json['email'] as String?) ?? '',
        createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? ''),
      );

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'email': email,
        'createdAt': createdAt?.toIso8601String(),
      };
}

/// One pair of tokens. The access token is short lived; the refresh token is
/// what buys a new pair, and the server spends it when it does.
@immutable
class CloudTokens {
  const CloudTokens({
    required this.accessToken,
    required this.refreshToken,
    required this.accessExpiresAt,
    this.refreshExpiresAt,
  });

  final String accessToken;
  final String refreshToken;
  final DateTime accessExpiresAt;
  final DateTime? refreshExpiresAt;

  /// True when the access token is gone or close enough that sending it would
  /// waste a request. A minute of slack covers a slow round trip.
  bool isStaleAt(DateTime now, {Duration skew = const Duration(seconds: 60)}) =>
      !now.isBefore(accessExpiresAt.subtract(skew));

  /// Reads the shape the API answers a sign-in with. `expiresIn` is seconds.
  factory CloudTokens.fromResponse(Map<String, Object?> json, DateTime now) {
    final access = json['accessToken'];
    final refresh = json['refreshToken'];
    if (access is! String || access.isEmpty) {
      throw const FormatException('The server did not send an access token.');
    }
    if (refresh is! String || refresh.isEmpty) {
      throw const FormatException('The server did not send a refresh token.');
    }
    final expiresIn = (json['expiresIn'] as num?)?.toInt() ?? 900;
    return CloudTokens(
      accessToken: access,
      refreshToken: refresh,
      accessExpiresAt: now.add(Duration(seconds: expiresIn)),
      refreshExpiresAt:
          DateTime.tryParse((json['refreshTokenExpiresAt'] as String?) ?? ''),
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'accessToken': accessToken,
        'refreshToken': refreshToken,
        'accessExpiresAt': accessExpiresAt.toUtc().toIso8601String(),
        'refreshExpiresAt': refreshExpiresAt?.toUtc().toIso8601String(),
      };

  factory CloudTokens.fromJson(Map<String, Object?> json) => CloudTokens(
        accessToken: (json['accessToken'] as String?) ?? '',
        refreshToken: (json['refreshToken'] as String?) ?? '',
        accessExpiresAt:
            DateTime.tryParse((json['accessExpiresAt'] as String?) ?? '') ??
                DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
        refreshExpiresAt:
            DateTime.tryParse((json['refreshExpiresAt'] as String?) ?? ''),
      );

  /// Never prints the tokens: this string can end up in a log or a crash
  /// report, and a token there is a token someone else can use.
  @override
  String toString() => 'CloudTokens(expires: $accessExpiresAt)';
}

/// What a successful sign-in, registration or refresh hands back.
@immutable
class AuthResult {
  const AuthResult({required this.user, required this.tokens});

  final CloudUser user;
  final CloudTokens tokens;
}

/// What the app keeps for a signed-in account. This is the whole payload of
/// the platform's secure storage entry.
@immutable
class StoredSession {
  const StoredSession({required this.user, required this.tokens});

  final CloudUser user;
  final CloudTokens tokens;

  Map<String, Object?> toJson() => <String, Object?>{
        'user': user.toJson(),
        'tokens': tokens.toJson(),
      };

  factory StoredSession.fromJson(Map<String, Object?> json) {
    final user = json['user'];
    final tokens = json['tokens'];
    if (user is! Map || tokens is! Map) {
      throw const FormatException('The saved sign-in is not readable.');
    }
    final parsed = StoredSession(
      user: CloudUser.fromJson(user.cast<String, Object?>()),
      tokens: CloudTokens.fromJson(tokens.cast<String, Object?>()),
    );
    if (parsed.user.id.isEmpty ||
        parsed.tokens.accessToken.isEmpty ||
        parsed.tokens.refreshToken.isEmpty) {
      throw const FormatException('The saved sign-in is incomplete.');
    }
    return parsed;
  }

  @override
  String toString() => 'StoredSession(${user.email})';
}

/// A task as the API sends it: the app's own task, plus the server's
/// bookkeeping. The field names match `Task.toJson`, so the body goes straight
/// into [Task.fromJson].
@immutable
class CloudTask {
  const CloudTask({
    required this.task,
    this.deletedAt,
    this.cursor = 0,
    this.serverUpdatedAt,
  });

  final Task task;

  /// Set on a tombstone: the row was deleted, and the server keeps it so the
  /// delete can reach every device.
  final DateTime? deletedAt;

  /// The server's pull position for this row.
  final int cursor;

  /// When the server last wrote the row, from the server's clock.
  final DateTime? serverUpdatedAt;

  bool get isDeleted => deletedAt != null;

  /// The moment that decides a conflict: a tombstone's delete time when there
  /// is one, otherwise the task's own `updatedAt`.
  DateTime get effectiveUpdatedAt => deletedAt ?? task.updatedAt;

  int get updatedAtMillis => effectiveUpdatedAt.millisecondsSinceEpoch;

  Map<String, Object?> toWire() => <String, Object?>{
        ...task.toJson(),
        'deletedAt': deletedAt?.toUtc().toIso8601String(),
      };

  factory CloudTask.fromJson(Map<String, Object?> json) => CloudTask(
        task: Task.fromJson(json),
        deletedAt: DateTime.tryParse((json['deletedAt'] as String?) ?? ''),
        cursor: (json['cursor'] as num?)?.toInt() ?? 0,
        serverUpdatedAt:
            DateTime.tryParse((json['serverUpdatedAt'] as String?) ?? ''),
      );

  @override
  String toString() =>
      'CloudTask(${task.id}, cursor: $cursor${isDeleted ? ', deleted' : ''})';
}

/// One page of a pull.
@immutable
class TaskPage {
  const TaskPage({
    required this.tasks,
    required this.cursor,
    required this.hasMore,
    this.serverTime,
  });

  final List<CloudTask> tasks;

  /// Where the next pull starts. The server's number, never the client clock.
  final int cursor;
  final bool hasMore;
  final DateTime? serverTime;
}

/// One item of a batch push. A rejected item does not stop the rest.
@immutable
class PushItemResult {
  const PushItemResult({
    required this.id,
    required this.applied,
    this.task,
    this.error,
    this.message,
  });

  final String? id;
  final bool applied;

  /// The stored copy on success, and the winning copy on a conflict.
  final CloudTask? task;
  final String? error;
  final String? message;

  factory PushItemResult.fromJson(Map<String, Object?> json) {
    final raw = json['task'];
    CloudTask? task;
    if (raw is Map) {
      try {
        task = CloudTask.fromJson(raw.cast<String, Object?>());
      } on FormatException {
        task = null;
      }
    }
    return PushItemResult(
      id: json['id'] as String?,
      applied: json['status'] == 'applied',
      task: task,
      error: json['error'] as String?,
      message: json['message'] as String?,
    );
  }
}

@immutable
class PushResult {
  const PushResult({required this.results, this.serverTime});

  final List<PushItemResult> results;
  final DateTime? serverTime;
}

/// What went wrong, in the terms the app has to show. The UI turns these into
/// sentences; nothing here is shown to anyone as it stands.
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
      const <String>{'missing_token', 'token_expired', 'invalid_token'}
          .contains(code);

  /// True when the session is over and only a new sign-in helps.
  bool get endsSession =>
      kind == CloudErrorKind.unauthorized && !isTokenProblem;

  @override
  String toString() => 'CloudException($code${status == null ? '' : ', $status'})';
}
