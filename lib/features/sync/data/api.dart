import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:todo_tasks/core/services/clock.dart';
import 'package:todo_tasks/core/network/api_client.dart';
import 'package:todo_tasks/features/sync/domain/entities/models.dart';

import 'package:todo_tasks/features/sync/domain/repositories/cloud_gateway.dart';

export 'package:todo_tasks/features/sync/domain/repositories/cloud_gateway.dart';

part 'api_helpers.dart';

/// Everything the app does to the cloud, as one interface.
///
/// Two implementations exist: [HttpCloudApi] talks to the Worker, and the
/// tests use a scripted fake. The sync engine only ever sees this interface,
/// which is what makes the sync rules testable with no server and no network.
class HttpCloudApi implements CloudApi {
  HttpCloudApi({
    required this.baseUrl,
    HttpTransport? transport,
    Clock clock = const Clock(),
  }) : _transport = transport ?? DioHttpTransport(),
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
    final body = await _sendHttp(
      _transport,
      baseUrl,
      _clock,
      'POST',
      '/api/auth/register',
      body: <String, Object?>{'email': email, 'password': password},
    );
    return _authResult(body, _clock);
  }

  @override
  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    final body = await _sendHttp(
      _transport,
      baseUrl,
      _clock,
      'POST',
      '/api/auth/login',
      body: <String, Object?>{'email': email, 'password': password},
    );
    return _authResult(body, _clock);
  }

  @override
  Future<AuthResult> refresh({required String refreshToken}) async {
    final body = await _sendHttp(
      _transport,
      baseUrl,
      _clock,
      'POST',
      '/api/auth/refresh',
      body: <String, Object?>{'refreshToken': refreshToken},
    );
    return _authResult(body, _clock);
  }

  @override
  Future<void> logout({required String refreshToken}) async {
    await _sendHttp(
      _transport,
      baseUrl,
      _clock,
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
    final body = await _sendHttp(
      _transport,
      baseUrl,
      _clock,
      'GET',
      '/api/tasks',
      accessToken: accessToken,
      query: <String, String>{'cursor': '$cursor', 'limit': '$limit'},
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
    final body = await _sendHttp(
      _transport,
      baseUrl,
      _clock,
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
          if (entry is Map)
            PushItemResult.fromJson(entry.cast<String, Object?>()),
      ],
      serverTime: DateTime.tryParse((body['serverTime'] as String?) ?? ''),
    );
  }

  @override
  Future<CloudTask> deleteTask({
    required String accessToken,
    required String id,
  }) async {
    final body = await _sendHttp(
      _transport,
      baseUrl,
      _clock,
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

  static CloudException _offline() => const CloudException(
    kind: CloudErrorKind.offline,
    code: 'offline',
    message: 'No connection to the server.',
  );

  static CloudErrorKind _kindFor(int status) {
    if (status == 401 || status == 403) return CloudErrorKind.unauthorized;
    if (status == 409) return CloudErrorKind.conflict;
    if (status == 404) return CloudErrorKind.notFound;
    if (status >= 400 && status < 500) return CloudErrorKind.badRequest;
    if (status >= 500) return CloudErrorKind.server;
    return CloudErrorKind.unknown;
  }
}
