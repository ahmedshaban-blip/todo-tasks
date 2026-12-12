import 'dart:async';

import 'package:todo_tasks/features/sync/domain/entities/models.dart';

/// What the app needs from the sync server, as the screens and the sync
/// controller use it.
abstract class CloudApi {
  Future<AuthResult> register({
    required String email,
    required String password,
  });

  Future<AuthResult> login({required String email, required String password});

  Future<AuthResult> refresh({required String refreshToken});

  Future<void> logout({required String refreshToken});

  /// Everything the server changed above [cursor], oldest first.
  Future<TaskPage> pull({
    required String accessToken,
    int cursor = 0,
    int limit = 200,
  });

  /// Up to 200 changed tasks in one call. Each item is applied or refused on
  /// its own, so one bad row cannot hold back the rest.
  Future<PushResult> push({
    required String accessToken,
    required List<CloudTask> tasks,
  });

  /// Deletes one task, leaving a tombstone the other devices will see.
  Future<CloudTask> deleteTask({
    required String accessToken,
    required String id,
  });
}

/// The Worker, over HTTP.
///
/// The address is read on every call rather than captured once, so changing the
/// Worker address in Settings takes effect without a restart.
