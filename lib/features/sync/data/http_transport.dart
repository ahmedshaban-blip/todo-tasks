import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// One HTTP answer, as text. Everything above this layer deals in JSON.
class HttpReply {
  const HttpReply({required this.status, required this.body});

  final int status;
  final String body;
}

/// The one thing the API client needs from the network.
///
/// It is an interface so the client's own logic (addresses, headers, error
/// codes, the token refresh contract) can be tested without a server, and so
/// the tests never open a socket.
abstract class HttpTransport {
  Future<HttpReply> send({
    required String method,
    required Uri url,
    required Map<String, String> headers,
    String? body,
  });
}

/// A real request over the platform's HTTP stack.
class IoHttpTransport implements HttpTransport {
  IoHttpTransport({this.timeout = const Duration(seconds: 20)});

  final Duration timeout;

  @override
  Future<HttpReply> send({
    required String method,
    required Uri url,
    required Map<String, String> headers,
    String? body,
  }) async {
    final client = HttpClient()..connectionTimeout = timeout;
    try {
      final request = await client.openUrl(method, url).timeout(timeout);
      headers.forEach(request.headers.set);
      if (body != null) {
        final bytes = utf8.encode(body);
        request.headers.contentLength = bytes.length;
        request.add(bytes);
      }
      final response = await request.close().timeout(timeout);
      final text = await response
          .transform(utf8.decoder)
          .join()
          .timeout(timeout);
      return HttpReply(status: response.statusCode, body: text);
    } finally {
      // One request per client: no keep-alive pool to leak, and no half-open
      // socket holding the app's shutdown.
      client.close(force: true);
    }
  }
}
