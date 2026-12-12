import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:todo_tasks/core/network/dio_factory.dart';
import 'package:todo_tasks/core/network/interceptors/auth_interceptor.dart';
import 'package:todo_tasks/core/network/network_info.dart';

void main() {
  group('AuthInterceptor', () {
    test('adds the session token to a request that has none', () async {
      final dio = Dio(
        BaseOptions(
          validateStatus: (_) => true,
          responseType: ResponseType.plain,
        ),
      )..interceptors.add(AuthInterceptor(accessToken: () async => 'tok-1'));

      // The adapter answers without a socket, so the header can be inspected
      // exactly as the server would receive it.
      String? seen;
      dio.httpClientAdapter = _CapturingAdapter(
        (options) => seen = options.headers[AuthInterceptor.header] as String?,
      );

      await dio.requestUri<String>(Uri.parse('https://example.test/api/tasks'));

      expect(seen, 'Bearer tok-1');
    });

    test('leaves a header the API layer set on purpose', () async {
      final dio = Dio(
        BaseOptions(
          validateStatus: (_) => true,
          responseType: ResponseType.plain,
        ),
      )..interceptors.add(AuthInterceptor(accessToken: () async => 'stale'));

      String? seen;
      dio.httpClientAdapter = _CapturingAdapter(
        (options) => seen = options.headers[AuthInterceptor.header] as String?,
      );

      await dio.requestUri<String>(
        Uri.parse('https://example.test/api/tasks'),
        options: Options(
          headers: <String, String>{'authorization': 'Bearer fresh'},
        ),
      );

      expect(seen, 'Bearer fresh');
    });

    test('sends unsigned when nobody is signed in', () async {
      final dio = Dio(
        BaseOptions(
          validateStatus: (_) => true,
          responseType: ResponseType.plain,
        ),
      )..interceptors.add(AuthInterceptor(accessToken: () async => null));

      String? seen;
      dio.httpClientAdapter = _CapturingAdapter(
        (options) => seen = options.headers[AuthInterceptor.header] as String?,
      );

      await dio.requestUri<String>(Uri.parse('https://example.test/api/tasks'));

      expect(seen, isNull);
    });
  });

  group('DioFactory', () {
    test('carries the app timeout and no retries', () {
      final dio = DioFactory.build();
      expect(dio.options.connectTimeout, DioFactory.defaultTimeout);
      expect(dio.options.receiveTimeout, DioFactory.defaultTimeout);
      expect(dio.options.validateStatus(400), isTrue);
      expect(dio.options.validateStatus(500), isTrue);
    });

    test('wires the token interceptor only when a token source is given', () {
      expect(
        DioFactory.build().interceptors.whereType<AuthInterceptor>(),
        isEmpty,
      );
      expect(
        DioFactory.build(accessToken: () async => 'x').interceptors
            .whereType<AuthInterceptor>(),
        hasLength(1),
      );
    });
  });

  group('IoNetworkInfo', () {
    test('reports a host that cannot resolve as no connection', () async {
      final info = IoNetworkInfo(
        host: 'no-such-host.invalid',
        timeout: const Duration(milliseconds: 200),
      );
      expect(await info.isConnected, isFalse);
    });
  });
}

/// Answers every request locally and hands the outgoing options to a callback.
class _CapturingAdapter implements HttpClientAdapter {
  _CapturingAdapter(this.onRequest);

  final void Function(RequestOptions options) onRequest;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    onRequest(options);
    return ResponseBody.fromString(
      '{}',
      200,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
