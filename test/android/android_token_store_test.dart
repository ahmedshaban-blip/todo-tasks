import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:todo_tasks/features/sync/domain/cloud_session.dart';
import 'package:todo_tasks/features/sync/domain/entities/models.dart';
import 'package:todo_tasks/features/sync/domain/entities/sync_state.dart';
import 'package:todo_tasks/features/sync/data/datasources/token_store.dart';
import 'package:todo_tasks/core/services/clock.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/data/datasources/task_store.dart';

import '../cloud/fakes.dart';

import 'package:todo_tasks/features/sync/data/datasources/sync_state_store.dart';

/// Stands in for the native side of `flutter_secure_storage`: on Android that
/// is the Android Keystore, which a unit test cannot open. Everything above it
/// is the real code.
class FakeSecureStorage extends FlutterSecureStoragePlatform
    with MockPlatformInterfaceMixin {
  final Map<String, String> values = <String, String>{};

  int writes = 0;
  int deletes = 0;
  int reads = 0;
  bool failReads = false;

  @override
  Future<void> write({
    required String key,
    required String value,
    required Map<String, String> options,
  }) async {
    writes++;
    values[key] = value;
  }

  @override
  Future<String?> read({
    required String key,
    required Map<String, String> options,
  }) async {
    reads++;
    if (failReads) {
      throw PlatformException(code: 'storage_unavailable');
    }
    return values[key];
  }

  @override
  Future<bool> containsKey({
    required String key,
    required Map<String, String> options,
  }) async => values.containsKey(key);

  @override
  Future<void> delete({
    required String key,
    required Map<String, String> options,
  }) async {
    deletes++;
    values.remove(key);
  }

  @override
  Future<Map<String, String>> readAll({
    required Map<String, String> options,
  }) async => Map<String, String>.of(values);

  @override
  Future<void> deleteAll({required Map<String, String> options}) async {
    values.clear();
  }

  @override
  Future<SecureStorageUpgradeStatus> checkUpgradeStatus({
    required Map<String, String> options,
  }) async => SecureStorageUpgradeStatus.unsupported;
}

void main() {
  late FakeSecureStorage storage;

  setUp(() {
    storage = FakeSecureStorage();
    FlutterSecureStoragePlatform.instance = storage;
  });

  /// The sign-in the app saves: who it is, and the two tokens.
  StoredSession session({
    String access = 'access-secret',
    String refresh = 'refresh-secret',
  }) => storedSession(access: access, refresh: refresh);

  test(
    'the session is written to the platform store, under one versioned key',
    () async {
      final store = SecureTokenStore();

      await store.write(session());

      expect(storage.values.keys, <String>[SecureTokenStore.key]);
      expect(storage.writes, 1);
      final saved = jsonDecode(
        storage.values[SecureTokenStore.key]!,
      ) as Map<String, Object?>;
      expect(saved['user'], isA<Map<String, Object?>>());
      expect(jsonEncode(saved), contains('ahmed@example.com'));
      expect(jsonEncode(saved), contains('refresh-secret'));
    },
  );

  test('what was written is what a restart reads back', () async {
    await SecureTokenStore().write(session());

    final restored = await SecureTokenStore().read();

    expect(restored, isNotNull);
    expect(restored!.user.email, 'ahmed@example.com');
    expect(restored.tokens.refreshToken, 'refresh-secret');
    expect(storage.reads, 1);
  });

  test('signing out deletes the entry rather than blanking it', () async {
    final store = SecureTokenStore();
    await store.write(session());

    await store.clear();

    expect(storage.values, isEmpty);
    expect(storage.deletes, 1);
    expect(await store.read(), isNull);
  });

  test('an entry that cannot be read is no sign-in, not a crash', () async {
    storage.values[SecureTokenStore.key] = 'not json at all';

    expect(await SecureTokenStore().read(), isNull);
  });

  test(
    'a store that cannot be read is not the same as nobody signed in',
    () async {
      storage.failReads = true;
      final cloud = CloudSession(
        api: FakeCloudApi(),
        tokens: SecureTokenStore(),
        clock: cloudClock(),
      );

      final readable = await cloud.restore();

      expect(readable, isFalse);
      expect(cloud.storageError, isNotNull);
      expect(cloud.isSignedIn, isFalse);
    },
  );

  test('signing out through the session removes the platform entry', () async {
    await SecureTokenStore().write(session());
    final api = FakeCloudApi();
    final cloud = CloudSession(
      api: api,
      tokens: SecureTokenStore(),
      clock: cloudClock(),
    );
    await cloud.restore();
    expect(cloud.isSignedIn, isTrue);

    await cloud.signOut();

    expect(storage.values, isEmpty);
    expect(cloud.isSignedIn, isFalse);
    expect(api.calls, contains('logout'));
  });

  test('no file in the data folder carries a token', () async {
    final dir = await Directory.systemTemp.createTemp('todo_android_store');
    addTearDown(() async {
      if (await dir.exists()) await dir.delete(recursive: true);
    });
    final clock = FixedClock(DateTime(2026, 12, 8, 9, 30));

    await TaskStore(dataDir: dir, clock: clock).save(<Task>[
      Task(
        id: 't1',
        title: 'Call the bank',
        createdAt: DateTime(2026, 12, 1, 8),
        updatedAt: DateTime(2026, 12, 1, 8),
      ),
    ]);
    await SyncStateStore(
      dataDir: dir.path,
    ).save(SyncState(ownerUserId: 'u_ahmed', ownerEmail: 'ahmed@example.com'));
    await SecureTokenStore().write(session());

    final files = await dir
        .list(recursive: true)
        .where((entity) => entity is File)
        .cast<File>()
        .toList();
    expect(files, isNotEmpty);
    for (final file in files) {
      final text = await file.readAsString();
      expect(
        text,
        isNot(contains('access-secret')),
        reason: '${file.path} must never carry an access token',
      );
      expect(
        text,
        isNot(contains('refresh-secret')),
        reason: '${file.path} must never carry a refresh token',
      );
    }
    // The same tokens are in the platform store, which is the only place they
    // are meant to be.
    expect(storage.values.values.join(), contains('refresh-secret'));
  });
}
