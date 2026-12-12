import 'package:todo_tasks/core/services/clock.dart';
import 'package:todo_tasks/core/utils/listeners.dart';
import 'package:todo_tasks/features/sync/domain/entities/models.dart';
import 'package:todo_tasks/features/sync/domain/repositories/cloud_gateway.dart';
import 'package:todo_tasks/features/sync/domain/repositories/token_storage.dart';

/// Who is signed in, and how a request gets a token that still works.
///
/// The access token lives 15 minutes, so every call goes through [authorized]:
/// it refreshes a stale token first, and if the server rejects a token anyway
/// it refreshes once and tries again. A refused refresh ends the session
/// instead of retrying forever, because only a new sign-in can fix that.
class CloudSession with Listeners {
  CloudSession({
    required CloudApi api,
    required TokenStore tokens,
    Clock clock = const Clock(),
  })  : _api = api,
        _tokens = tokens,
        _clock = clock;

  final CloudApi _api;
  final TokenStore _tokens;
  final Clock _clock;

  StoredSession? _session;
  String? _storageError;
  Future<StoredSession>? _refreshing;

  CloudUser? get user => _session?.user;

  bool get isSignedIn => _session != null;

  /// Set when the platform's secret store could not be read or written. The
  /// app keeps working; the sign-in just will not survive a restart, and the
  /// account screen says so.
  String? get storageError => _storageError;

  /// Reads the saved sign-in. Returns false when the secret store could not be
  /// read at all, which is different from "nobody is signed in" and must not
  /// be treated as a reason to throw local data away.
  Future<bool> restore() async {
    try {
      _session = await _tokens.read();
      _storageError = null;
      notifyListeners();
      return true;
    } on Object catch (error) {
      _session = null;
      _storageError = 'The saved sign-in could not be read: $error';
      notifyListeners();
      return false;
    }
  }

  Future<void> signIn({required String email, required String password}) async {
    final result = await _api.login(email: email, password: password);
    await _adopt(result);
  }

  Future<void> register({
    required String email,
    required String password,
  }) async {
    final result = await _api.register(email: email, password: password);
    await _adopt(result);
  }

  /// Ends the session: revokes the refresh token on the server when the network
  /// answers, then removes it from this computer whatever happened.
  Future<void> signOut() async {
    final current = _session;
    _session = null;
    notifyListeners();
    if (current != null) {
      try {
        await _api.logout(refreshToken: current.tokens.refreshToken);
      } on Object {
        // Offline, or the token was already spent. The local sign-out is what
        // the person asked for, and it has already happened.
      }
    }
    await _clearTokens();
  }

  /// Runs one authenticated call, with a token the server will accept.
  Future<T> authorized<T>(Future<T> Function(String accessToken) action) async {
    var session = _session;
    if (session == null) {
      throw const CloudException(
        kind: CloudErrorKind.unauthorized,
        code: 'signed_out',
        message: 'Sign in first.',
      );
    }
    if (session.tokens.isStaleAt(_clock.now())) {
      session = await _refresh(session);
    }
    try {
      return await action(session.tokens.accessToken);
    } on CloudException catch (error) {
      if (!error.isTokenProblem) rethrow;
      final fresh = await _refresh(session);
      return await action(fresh.tokens.accessToken);
    }
  }

  Future<void> _adopt(AuthResult result) async {
    final next = StoredSession(user: result.user, tokens: result.tokens);
    _session = next;
    notifyListeners();
    await _persist(next);
  }

  /// One refresh at a time. Two sync steps that notice an expired token share
  /// the same call, because the server spends a refresh token when it uses it
  /// and a second attempt with the same one would fail.
  Future<StoredSession> _refresh(StoredSession current) {
    final pending = _refreshing;
    if (pending != null) return pending;
    late final Future<StoredSession> future;
    future = _doRefresh(current).whenComplete(() {
      if (identical(_refreshing, future)) _refreshing = null;
    });
    _refreshing = future;
    return future;
  }

  Future<StoredSession> _doRefresh(StoredSession current) async {
    final AuthResult result;
    try {
      result = await _api.refresh(refreshToken: current.tokens.refreshToken);
    } on CloudException catch (error) {
      if (error.kind == CloudErrorKind.unauthorized ||
          error.kind == CloudErrorKind.badRequest) {
        await _endSession();
        throw CloudException(
          kind: CloudErrorKind.unauthorized,
          code: 'session_ended',
          message: 'The session has ended. Sign in again.',
          status: error.status,
        );
      }
      // Offline or a server fault: the session stands, and the next attempt
      // will try again.
      rethrow;
    }
    final next = StoredSession(user: result.user, tokens: result.tokens);
    _session = next;
    notifyListeners();
    await _persist(next);
    return next;
  }

  Future<void> _endSession() async {
    _session = null;
    notifyListeners();
    await _clearTokens();
  }

  Future<void> _persist(StoredSession session) async {
    try {
      await _tokens.write(session);
      if (_storageError != null) {
        _storageError = null;
        notifyListeners();
      }
    } on Object catch (error) {
      _storageError = 'The sign-in could not be saved on this computer: $error';
      notifyListeners();
    }
  }

  Future<void> _clearTokens() async {
    try {
      await _tokens.clear();
      _storageError = null;
    } on Object catch (error) {
      _storageError = 'The saved sign-in could not be removed: $error';
    }
    notifyListeners();
  }
}
