import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';

import 'package:todo_tasks/core/network/dio_factory.dart';

/// One HTTP answer, as text. Everything above this layer deals in JSON.
class HttpReply {
  const HttpReply({required this.status, required this.body});

  final int status;
  final String body;
}

/// The one thing the API layer needs from the network.
///
/// It is an interface so the API's own logic (addresses, headers, error codes,
/// the token refresh contract) can be tested without a server, and so the tests
/// never open a socket.
abstract class HttpTransport {
  Future<HttpReply> send({
    required String method,
    required Uri url,
    required Map<String, String> headers,
    String? body,
  });
}

/// The real transport: one Dio client from [DioFactory].
class DioHttpTransport implements HttpTransport {
  DioHttpTransport({Dio? dio}) : _dio = dio ?? DioFactory.build();

  final Dio _dio;

  /// The timeout this transport was built with.
  Duration get timeout =>
      _dio.options.connectTimeout ?? DioFactory.defaultTimeout;

  @override
  Future<HttpReply> send({
    required String method,
    required Uri url,
    required Map<String, String> headers,
    String? body,
  }) async {
    try {
      final response = await _dio.requestUri<String>(
        url,
        data: body,
        options: Options(method: method, headers: headers),
      );
      return HttpReply(
        status: response.statusCode ?? 0,
        body: response.data ?? '',
      );
    } on DioException catch (error) {
      // The API layer above knows three failures: no answer, a timeout, and a
      // broken handshake. Dio's taxonomy is finer, so it is translated back to
      // exactly what the callers already handle.
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          throw TimeoutException('The server did not answer in time.');
        case DioExceptionType.badCertificate:
          throw const HandshakeException('The certificate was not trusted.');
        case DioExceptionType.connectionError:
        case DioExceptionType.unknown:
          final inner = error.error;
          if (inner is HandshakeException) throw inner;
          if (inner is SocketException) throw inner;
          throw const SocketException('No connection to the server.');
        case DioExceptionType.transformTimeout:
        case DioExceptionType.cancel:
        case DioExceptionType.badResponse:
          rethrow;
      }
    }
  }
}
