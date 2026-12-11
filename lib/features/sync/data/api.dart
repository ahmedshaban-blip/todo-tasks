import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:todo_tasks/core/clock.dart';
import 'package:todo_tasks/features/sync/data/http_transport.dart';
import 'package:todo_tasks/features/sync/data/models.dart';

/// Everything the app does to the cloud, as one interface.
///
/// Two implementations exist: [HttpCloudApi] talks to the Worker, and the
/// tests use a scripted fake. The sync engine only ever sees this interface,
/// which is what makes the sync rules testable with no server and no network.
abstract class CloudApi {
  Future<AuthResult> register({required String email, required String password});

  Future<AuthResult> login({required String email, required String password});

  Future<AuthResult> refresh({required String refreshToken});

  Future<void> logout({required String refreshToken});

  /// Everything the server changed above [cursor], oldest first.
  Future<TaskPage> pull({
    required String accessToken,
    int cursor = 0,
    int limit = 200,
  });

  /// Up to 200 changed tasks in one call. Each item is applied or refused on
  /// its own, so one bad row cannot hold back the rest.
  Future<PushResult> push({
    required String accessToken,
    required List<CloudTask> tasks,
  });

  /// Deletes one task, leaving a tombstone the other devices will see.
  Future<CloudTask> deleteTask({
    required String accessToken,
    required String id,
  });
}

/// The Worker, over HTTP.
///
/// The address is read on every call rather than captured once, so changing the
/// Worker address in Settings takes effect without a restart.
class HttpCloudApi implements CloudApi {
  HttpCloudApi({
    required this.baseUrl,
    HttpTransport? transport,
    Clock clock = const Clock(),
  })  : _transport = transport ?? IoHttpTransport(),
        _clock = clock;

  final Uri Function() baseUrl;
  final HttpTransport _transport;
  final Clock _clock;

  static const int maxBatch = 200;

  @override
  Future<AuthResult> register({
    required String email,
    required String password,
  }) async {
    final body = await _send(
      'POST',
      '/api/auth/register',
      body: <String, Object?>{'email': email, 'password': password},
    );
    return _authResult(body);
  }

  @override
  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    final body = await _send(
      'POST',
      '/api/auth/login',
      body: <String, Object?>{'email': email, 'password': password},
    );
    return _authResult(body);
  }

  @override
  Future<AuthResult> refresh({required String refreshToken}) async {
    final body = await _send(
      'POST',
      '/api/auth/refresh',
      body: <String, Object?>{'refreshToken': refreshToken},
    );
    return _authResult(body);
  }

  @override
  Future<void> logout({required String refreshToken}) async {
    await _send(
      'POST',
      '/api/auth/logout',
      body: <String, Object?>{'refreshToken': refreshToken},
    );
  }

  @override
  Future<TaskPage> pull({
    required String accessToken,
    int cursor = 0,
    int limit = 200,
  }) async {
    final body = await _send(
      'GET',
      '/api/tasks',
      accessToken: accessToken,
      query: <String, String>{
        'cursor': '$cursor',
        'limit': '$limit',
      },
    );
    final raw = body['tasks'];
    if (raw is! List) {
      throw const CloudException(
        kind: CloudErrorKind.unknown,
        code: 'bad_response',
        message: 'The server did not send a task list.',
      );
    }
    return TaskPage(
      tasks: <CloudTask>[
        for (final entry in raw)
          if (entry is Map) _parseTask(entry.cast<String, Object?>()),
      ],
      cursor: (body['cursor'] as num?)?.toInt() ?? cursor,
      hasMore: body['hasMore'] == true,
      serverTime: DateTime.tryParse((body['serverTime'] as String?) ?? ''),
    );
  }

  @override
  Future<PushResult> push({
    required String accessToken,
    required List<CloudTask> tasks,
  }) async {
    final body = await _send(
      'POST',
      '/api/sync',
      accessToken: accessToken,
      body: <String, Object?>{
        'tasks': <Object?>[for (final task in tasks) task.toWire()],
      },
    );
    final raw = body['results'];
    if (raw is! List) {
      throw const CloudException(
        kind: CloudErrorKind.unknown,
        code: 'bad_response',
        message: 'The server did not send a sync result.',
      );
    }
    return PushResult(
      results: <PushItemResult>[
        for (final entry in raw)
          if (entry is Map) PushItemResult.fromJson(entry.cast<String, Object?>()),
      ],
      serverTime: DateTime.tryParse((body['serverTime'] as String?) ?? ''),
    );
  }

  @override
  Future<CloudTask> deleteTask({
    required String accessToken,
    required String id,
  }) async {
    final body = await _send(
      'DELETE',
      '/api/tasks/${Uri.encodeComponent(id)}',
      accessToken: accessToken,
    );
    final raw = body['task'];
    if (raw is! Map) {
      throw const CloudException(
        kind: CloudErrorKind.unknown,
        code: 'bad_response',
        message: 'The server did not send the deleted task.',
      );
    }
    return _parseTask(raw.cast<String, Object?>());
  }

  AuthResult _authResult(Map<String, Object?> body) {
    final user = body['user'];
    if (user is! Map) {
      throw const CloudException(
        kind: CloudErrorKind.unknown,
        code: 'bad_response',
        message: 'The server did not send the account.',
      );
    }
    try {
      return AuthResult(
        user: CloudUser.fromJson(user.cast<String, Object?>()),
        tokens: CloudTokens.fromResponse(body, _clock.now()),
      );
    } on FormatException catch (error) {
      throw CloudException(
        kind: CloudErrorKind.unknown,
        code: 'bad_response',
        message: error.message,
      );
    }
  }

  CloudTask _parseTask(Map<String, Object?> json) {
    try {
      return CloudTask.fromJson(json);
    } on FormatException catch (error) {
      throw CloudException(
        kind: CloudErrorKind.unknown,
        code: 'bad_response',
        message: error.message,
      );
    }
  }

  Future<Map<String, Object?>> _send(
    String method,
    String path, {
    String? accessToken,
    Object? body,
    Map<String, String> query = const <String, String>{},
  }) async {
    final base = baseUrl();
    if (base.host.isEmpty) {
      throw const CloudException(
        kind: CloudErrorKind.misconfigured,
        code: 'not_configured',
        message: 'No Worker address is set.',
      );
    }
    final url = base.replace(
      path: path,
      queryParameters: query.isEmpty ? null : query,
    );

    final headers = <String, String>{'accept': 'application/json'};
    if (body != null) headers['content-type'] = 'application/json';
    if (accessToken != null) headers['authorization'] = 'Bearer $accessToken';

    final HttpReply reply;
    try {
      reply = await _transport.send(
        method: method,
        url: url,
        headers: headers,
        body: body == null ? null : jsonEncode(body),
      );
    } on SocketException {
      throw _offline();
    } on TimeoutException {
      throw _offline();
    } on HandshakeException {
      throw _offline();
    } on HttpException {
      throw _offline();
    }
    return _decode(reply);
  }

  static CloudException _offline() => const CloudException(
        kind: CloudErrorKind.offline,
        code: 'offline',
        message: 'No connection to the server.',
      );

  Map<String, Object?> _decode(HttpReply reply) {
    Map<String, Object?>? json;
    if (reply.body.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(reply.body);
        if (decoded is Map) json = decoded.cast<String, Object?>();
      } on FormatException {
        json = null;
      }
    }

    if (reply.status >= 200 && reply.status < 300) {
      return json ?? const <String, Object?>{};
    }

    final code = (json?['error'] as String?) ?? 'http_${reply.status}';
    final message = (json?['message'] as String?) ??
        'The server answered ${reply.status}.';

    CloudTask? serverTask;
    final details = json?['details'];
    if (details is Map && details['task'] is Map) {
      try {
        serverTask = _parseTask((details['task'] as Map).cast<String, Object?>());
      } on CloudException {
        serverTask = null;
      }
    }

    throw CloudException(
      kind: _kindFor(reply.status),
      code: code,
      message: message,
      status: reply.status,
      serverTask: serverTask,
    );
  }

  static CloudErrorKind _kindFor(int status) {
    if (status == 401 || status == 403) return CloudErrorKind.unauthorized;
    if (status == 409) return CloudErrorKind.conflict;
    if (status == 404) return CloudErrorKind.notFound;
    if (status >= 400 && status < 500) return CloudErrorKind.badRequest;
    if (status >= 500) return CloudErrorKind.server;
    return CloudErrorKind.unknown;
  }
}
