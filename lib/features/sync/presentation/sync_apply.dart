part of 'sync_controller.dart';

/// Turning a sync result into local state and a status the shell can show.

SyncStatus _act_statusFromException(SyncController a, CloudException error, int conflicts) {
    final (SyncPhase phase, SyncFailure failure) = switch (error.kind) {
      CloudErrorKind.offline => (SyncPhase.offline, SyncFailure.offline),
      CloudErrorKind.unauthorized => (SyncPhase.signedOut, SyncFailure.sessionEnded),
      CloudErrorKind.misconfigured => (SyncPhase.error, SyncFailure.notConfigured),
      CloudErrorKind.server => (SyncPhase.error, SyncFailure.server),
      CloudErrorKind.conflict => (SyncPhase.error, SyncFailure.rejected),
      CloudErrorKind.badRequest => (SyncPhase.error, SyncFailure.rejected),
      _ => (SyncPhase.error, SyncFailure.unknown),
    };
    return SyncStatus(
      phase: phase,
      failure: failure,
      detail: error.message,
      lastSyncedAt: a._status.lastSyncedAt,
      pendingCount: a._status.pendingCount,
      conflicts: conflicts,
    );
  }

Future<void> _act_applyPlan(SyncController a, SyncPlan plan) async {
    await a._replaceLocal(plan.tasks);
  }

Future<void> _act_replaceLocal(SyncController a, List<Task> tasks) async {
    a._applyingRemote = true;
    try {
      await a._repository.replaceFromSync(tasks);
    } finally {
      a._applyingRemote = false;
    }
  }

void _act_emit(SyncController a, SyncStatus status) {
    a._status = status;
    a._notify();
  }

void _act_onRepositoryChanged(SyncController a) {
    if (a._applyingRemote || a._running != null || !a._session.isSignedIn) return;
    a._debounce?.cancel();
    a._debounce = Timer(const Duration(seconds: 3), () {
      if (a._session.isSignedIn) unawaited(a.syncNow());
    });
  }
