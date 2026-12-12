part of 'api.dart';

/// Turning what the server said into the app's own shapes.
AuthResult _authResult(Map<String, Object?> body, Clock clock) {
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
      tokens: CloudTokens.fromResponse(body, clock.now()),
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
  final message =
      (json?['message'] as String?) ?? 'The server answered ${reply.status}.';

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
    kind: HttpCloudApi._kindFor(reply.status),
    code: code,
    message: message,
    status: reply.status,
    serverTask: serverTask,
  );
}

Future<Map<String, Object?>> _sendHttp(
  HttpTransport transport,
  Uri Function() baseUrl,
  Clock clock,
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
    reply = await transport.send(
      method: method,
      url: url,
      headers: headers,
      body: body == null ? null : jsonEncode(body),
    );
  } on SocketException {
    throw HttpCloudApi._offline();
  } on TimeoutException {
    throw HttpCloudApi._offline();
  } on HandshakeException {
    throw HttpCloudApi._offline();
  } on HttpException {
    throw HttpCloudApi._offline();
  }
  return _decode(reply);
}
