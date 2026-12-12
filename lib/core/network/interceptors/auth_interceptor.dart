import 'package:dio/dio.dart';

/// Puts the session's access token on a request that does not already carry one.
///
/// The token comes from the same store the API layer reads, through the
/// callback the composition root supplies, so there is one source of truth and
/// no second copy of the session anywhere in the network stack. A request that
/// already carries an `authorization` header keeps it: the API layer refreshes
/// the token and passes the fresh one explicitly, and that value must win.
class AuthInterceptor extends Interceptor {
  const AuthInterceptor({required this.accessToken});

  /// Reads the current token, or null when nobody is signed in.
  final Future<String?> Function() accessToken;

  static const String header = 'authorization';

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.headers.containsKey(header)) {
      handler.next(options);
      return;
    }
    try {
      final token = await accessToken();
      if (token != null && token.isNotEmpty) {
        options.headers[header] = 'Bearer $token';
      }
    } on Object {
      // A store that cannot be read is not a reason to fail the request: the
      // call goes out unsigned and the server answers 401, which the API layer
      // already turns into the sign-in state it shows.
    }
    handler.next(options);
  }
}
