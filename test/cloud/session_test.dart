import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:todo_tasks/features/sync/domain/cloud_session.dart';
import 'package:todo_tasks/features/sync/domain/entities/models.dart';
import 'package:todo_tasks/features/sync/data/datasources/token_store.dart';

import 'fakes.dart';

import 'package:todo_tasks/features/sync/domain/repositories/token_storage.dart';

/// The token half of the cloud: when a token is refreshed, what happens when
/// the server refuses, and what is kept on this computer afterwards.
void main() {
  final now = DateTime(2026, 12, 8, 10, 0);

  CloudSession sessionWith({
    required FakeCloudApi api,
    required TokenStore tokens,
  }) {
    return CloudSession(api: api, tokens: tokens, clock: cloudClock(now));
  }

  test('a fresh access token is sent as it is', () async {
    final api = FakeCloudApi();
    final tokens = MemoryTokenStore(
      storedSession(expiresAt: now.add(const Duration(minutes: 15))),
    );
    final session = sessionWith(api: api, tokens: tokens);
    await session.restore();

    final used = await session.authorized((token) async => token);

    expect(used, 'access-1');
    expect(api.calls, isEmpty);
  });

  test('a stale access token is refreshed before the call', () async {
    final api = FakeCloudApi()
      ..onRefresh = (_) async => authResult(
        access: 'access-2',
        refresh: 'refresh-2',
        expiresAt: now.add(const Duration(minutes: 15)),
      );
    final tokens = MemoryTokenStore(
      storedSession(expiresAt: now.add(const Duration(seconds: 20))),
    );
    final session = sessionWith(api: api, tokens: tokens);
    await session.restore();

    final used = await session.authorized((token) async => token);

    expect(used, 'access-2');
    expect(api.calls, <String>['refresh']);
    // The new pair is what this computer keeps; the spent one is gone.
    expect(tokens.saved?.tokens.accessToken, 'access-2');
    expect(tokens.saved?.tokens.refreshToken, 'refresh-2');
  });

  test(
    'a token the server refuses is refreshed once and the call retried',
    () async {
      var attempt = 0;
      final api = FakeCloudApi()
        ..onRefresh = (_) async => authResult(
          access: 'access-2',
          refresh: 'refresh-2',
          expiresAt: now.add(const Duration(minutes: 15)),
        );
      final session = sessionWith(
        api: api,
        tokens: MemoryTokenStore(
          storedSession(expiresAt: now.add(const Duration(minutes: 15))),
        ),
      );
      await session.restore();

      final used = await session.authorized((token) async {
        attempt++;
        if (token == 'access-1') {
          throw const CloudException(
            kind: CloudErrorKind.unauthorized,
            code: 'token_expired',
            message: 'Your session has expired. Sign in again.',
            status: 401,
          );
        }
        return token;
      });

      expect(used, 'access-2');
      expect(attempt, 2);
      expect(api.calls, <String>['refresh']);
    },
  );

  test('a refused refresh ends the session and removes the tokens', () async {
    final api = FakeCloudApi()
      ..onRefresh = (_) async => throw const CloudException(
        kind: CloudErrorKind.unauthorized,
        code: 'invalid_refresh_token',
        message: 'That session has ended. Sign in again.',
        status: 401,
      );
    final tokens = MemoryTokenStore(
      storedSession(expiresAt: now.add(const Duration(seconds: 10))),
    );
    final session = sessionWith(api: api, tokens: tokens);
    await session.restore();

    await expectLater(
      session.authorized((token) async => token),
      throwsA(
        isA<CloudException>().having(
          (error) => error.code,
          'code',
          'session_ended',
        ),
      ),
    );

    expect(session.isSignedIn, isFalse);
    expect(tokens.saved, isNull);
  });

  test(
    'two calls that need a refresh share one, because the server spends it',
    () async {
      final gate = Completer<void>();
      var refreshes = 0;
      final api = FakeCloudApi()
        ..onRefresh = (_) async {
          refreshes++;
          await gate.future;
          return authResult(
            access: 'access-2',
            refresh: 'refresh-2',
            expiresAt: now.add(const Duration(minutes: 15)),
          );
        };
      final session = sessionWith(
        api: api,
        tokens: MemoryTokenStore(
          storedSession(expiresAt: now.add(const Duration(seconds: 10))),
        ),
      );
      await session.restore();

      final first = session.authorized((token) async => token);
      final second = session.authorized((token) async => token);
      gate.complete();

      expect(await first, 'access-2');
      expect(await second, 'access-2');
      expect(refreshes, 1);
    },
  );

  test(
    'being offline during a refresh keeps the session and the tokens',
    () async {
      final api = FakeCloudApi()
        ..onRefresh = (_) async => throw const CloudException(
          kind: CloudErrorKind.offline,
          code: 'offline',
          message: 'No connection to the server.',
        );
      final tokens = MemoryTokenStore(
        storedSession(expiresAt: now.add(const Duration(seconds: 10))),
      );
      final session = sessionWith(api: api, tokens: tokens);
      await session.restore();

      await expectLater(
        session.authorized((token) async => token),
        throwsA(
          isA<CloudException>().having(
            (error) => error.kind,
            'kind',
            CloudErrorKind.offline,
          ),
        ),
      );

      expect(session.isSignedIn, isTrue);
      expect(tokens.saved, isNotNull);
      expect(tokens.clears, 0);
    },
  );

  test('signing out revokes the session and removes the tokens', () async {
    var revoked = '';
    final api = FakeCloudApi()..onLogout = (token) async => revoked = token;
    final tokens = MemoryTokenStore(storedSession());
    final session = sessionWith(api: api, tokens: tokens);
    await session.restore();

    await session.signOut();

    expect(revoked, 'refresh-1');
    expect(tokens.saved, isNull);
    expect(session.isSignedIn, isFalse);
  });

  test(
    'signing out still removes the tokens when the server cannot be reached',
    () async {
      final api = FakeCloudApi()
        ..onLogout = (_) async => throw const CloudException(
          kind: CloudErrorKind.offline,
          code: 'offline',
          message: 'No connection to the server.',
        );
      final tokens = MemoryTokenStore(storedSession());
      final session = sessionWith(api: api, tokens: tokens);
      await session.restore();

      await session.signOut();

      expect(tokens.saved, isNull);
      expect(session.isSignedIn, isFalse);
    },
  );

  test(
    'a secret store that cannot be read is not the same as no sign-in',
    () async {
      final api = FakeCloudApi();
      final session = sessionWith(api: api, tokens: _BrokenTokenStore());
      final ok = await session.restore();

      expect(ok, isFalse);
      expect(session.isSignedIn, isFalse);
      expect(session.storageError, isNotNull);
    },
  );

  test('a sign-in that cannot be saved says so but still signs in', () async {
    final api = FakeCloudApi()..onLogin = (_, _) async => authResult();
    final session = sessionWith(api: api, tokens: _BrokenTokenStore());

    await session.signIn(email: 'ahmed@example.com', password: 'password1');

    expect(session.isSignedIn, isTrue);
    expect(session.storageError, isNotNull);
  });
}

class _BrokenTokenStore implements TokenStore {
  @override
  Future<void> clear() async => throw StateError('no store');

  @override
  Future<StoredSession?> read() async => throw StateError('no store');

  @override
  Future<void> write(StoredSession session) async =>
      throw StateError('no store');
}
