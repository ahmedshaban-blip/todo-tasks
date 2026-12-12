import 'package:dio/dio.dart';

import 'package:todo_tasks/core/network/interceptors/auth_interceptor.dart';
import 'package:todo_tasks/core/network/interceptors/logging_interceptor.dart';

/// The app's HTTP client, configured once.
///
/// Every request goes through this factory's client, so the timeout, the
/// user agent and the interceptors are the same everywhere and no feature has
/// to remember them.
class DioFactory {
  const DioFactory._();

  /// The timeout the app has always used for a cloud call.
  static const Duration defaultTimeout = Duration(seconds: 20);

  static Dio build({
    Duration timeout = defaultTimeout,
    bool log = false,
    Future<String?> Function()? accessToken,
  }) {
    final dio = Dio(
      BaseOptions(
        connectTimeout: timeout,
        receiveTimeout: timeout,
        sendTimeout: timeout,
        responseType: ResponseType.plain,
        // Status codes are the API layer's business: it maps them to typed
        // failures itself, so a 4xx must arrive as a reply, not an exception.
        validateStatus: (_) => true,
        headers: const <String, Object>{'accept': 'application/json'},
      ),
    );
    if (accessToken != null) {
      dio.interceptors.add(AuthInterceptor(accessToken: accessToken));
    }
    if (log) dio.interceptors.add(const LoggingInterceptor());
    return dio;
  }
}
