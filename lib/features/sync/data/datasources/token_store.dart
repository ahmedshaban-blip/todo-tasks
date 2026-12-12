import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:todo_tasks/features/sync/domain/entities/models.dart';
import 'package:todo_tasks/features/sync/domain/repositories/token_storage.dart';

/// The platform's own secret store: Windows Credential Manager on Windows,
/// the Keychain on macOS, libsecret on Linux. The value is encrypted at rest
/// and is not readable as text in any file the user or a backup can open.
class SecureTokenStore implements TokenStore {
  SecureTokenStore({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  /// Versioned, and free of the characters Windows rejects in a credential
  /// target name.
  static const String key = 'todo_tasks.session.v1';

  final FlutterSecureStorage _storage;

  @override
  Future<StoredSession?> read() async {
    final raw = await _storage.read(key: key);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return StoredSession.fromJson(decoded.cast<String, Object?>());
    } on FormatException {
      // A half-written or older entry: treat it as no sign-in at all. The
      // tokens in it cannot be used anyway.
      return null;
    }
  }

  @override
  Future<void> write(StoredSession session) =>
      _storage.write(key: key, value: jsonEncode(session.toJson()));

  @override
  Future<void> clear() => _storage.delete(key: key);
}

/// A store that lives in memory only. Used by the tests, and by nothing in the
/// running app.
class MemoryTokenStore implements TokenStore {
  MemoryTokenStore([this._session]);

  StoredSession? _session;

  int writes = 0;
  int clears = 0;

  StoredSession? get saved => _session;

  @override
  Future<StoredSession?> read() async => _session;

  @override
  Future<void> write(StoredSession session) async {
    writes++;
    _session = session;
  }

  @override
  Future<void> clear() async {
    clears++;
    _session = null;
  }
}
