import 'package:dio/dio.dart';

/// Says what was called and how it went, and nothing else.
///
/// No headers, no bodies, no tokens: a request body here carries an email and a
/// password, and an authorization header carries the session. The line is the
/// method, the path, the status and how long it took.
class LoggingInterceptor extends Interceptor {
  const LoggingInterceptor({this.log = _defaultLog});

  final void Function(String line) log;

  static void _defaultLog(String line) {
    // Kept behind `assert` so a release build does not print at all, and a
    // debug build shows the shape of the traffic without any of its content.
    assert(() {
      // ignore: avoid_print
      print(line);
      return true;
    }());
  }

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra['startedAt'] = DateTime.now();
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    log(_line(response.requestOptions, response.statusCode));
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    log(_line(err.requestOptions, err.response?.statusCode));
    handler.next(err);
  }

  String _line(RequestOptions options, int? status) {
    final started = options.extra['startedAt'];
    final took = started is DateTime
        ? ' in ${DateTime.now().difference(started).inMilliseconds}ms'
        : '';
    return '${options.method} ${options.uri.path} '
        '-> ${status ?? 'no answer'}$took';
  }
}
