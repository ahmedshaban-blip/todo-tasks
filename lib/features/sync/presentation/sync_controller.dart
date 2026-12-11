import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:todo_tasks/core/clock.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/data/task_repository.dart';
import 'package:todo_tasks/features/sync/data/account_cache.dart';
import 'package:todo_tasks/features/sync/data/api.dart';
import 'package:todo_tasks/features/sync/domain/cloud_session.dart';
import 'package:todo_tasks/features/sync/data/models.dart';
import 'package:todo_tasks/features/sync/domain/sync_engine.dart';
import 'package:todo_tasks/features/sync/data/sync_state.dart';

/// The five things the indicator can honestly say.
enum SyncPhase {
  /// Nobody is signed in, so there is nothing to sync.
  signedOut,

  /// Everything the server knows about is here, and everything here is there.
  idle,

  syncing,

  /// No answer from the server. The local copy is unaffected.
  offline,

  /// The server answered, and something was wrong: a refusal, a server fault,
  /// or an address that is not set up yet.
  error,
}

enum SyncFailure {
  offline,
  sessionEnded,
  notConfigured,
  server,

  /// The server refused some rows. [SyncStatus.detail] carries its message.
  rejected,

  unknown,
}

@immutable
class SyncStatus {
  const SyncStatus({
    this.phase = SyncPhase.signedOut,
    this.failure,
    this.detail,
    this.lastSyncedAt,
    this.pendingCount = 0,
    this.conflicts = 0,
  });

  final SyncPhase phase;
  final SyncFailure? failure;

  /// The server's own words for what went wrong, when it gave any. Shown as
  /// the reason instead of a generic failure.
  final String? detail;
  final DateTime? lastSyncedAt;

  /// Local changes the server has not accepted yet.
  final int pendingCount;

  /// Rows where the server's copy was newer and won, in the last run.
  final int conflicts;

  bool get isBusy => phase == SyncPhase.syncing;

  bool get hasProblem =>
      phase == SyncPhase.offline || phase == SyncPhase.error;

  SyncStatus copyWith({
    SyncPhase? phase,
    SyncFailure? failure,
    String? detail,
    DateTime? lastSyncedAt,
    int? pendingCount,
    int? conflicts,
  }) {
    return SyncStatus(
      phase: phase ?? this.phase,
      failure: failure ?? this.failure,
      detail: detail ?? this.detail,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      pendingCount: pendingCount ?? this.pendingCount,
      conflicts: conflicts ?? this.conflicts,
    );
  }
}

/// Runs the sync loop and says what happened.
///
/// One run is: pull everything above the stored cursor, push the deletes, push
/// the changed rows, then remember the cursor. The order matters: pulling first
/// means a row that changed on both sides is compared against the newest
/// version, and the server's own conflict rule decides it.
class SyncController extends ChangeNotifier {
  SyncController({
    required CloudApi api,
    required CloudSession session,
    required TaskRepository repository,
    required SyncStateStore stateStore,
    required AccountCache cache,
    Clock clock = const Clock(),
    SyncEngine engine = const SyncEngine(),
  })  : _api = api,
        _session = session,
        _repository = repository,
        _stateStore = stateStore,
        _cache = cache,
        _clock = clock,
        _engine = engine {
    _status = _session.isSignedIn
        ? const SyncStatus(phase: SyncPhase.idle)
        : const SyncStatus();
    _session.addListener(_onSessionChanged);
    _repository.addListener(_onRepositoryChanged);
  }

  final CloudApi _api;
  final CloudSession _session;
  final TaskRepository _repository;
  final SyncStateStore _stateStore;
  final AccountCache _cache;
  final Clock _clock;
  final SyncEngine _engine;

  SyncStatus _status = const SyncStatus();
  Future<void>? _running;
  bool _applyingRemote = false;
  Timer? _timer;
  Timer? _debounce;

  SyncStatus get status => _status;

  /// Syncs on its own while signed in: every [interval], and a few seconds
  /// after a local change.
  void start({Duration interval = const Duration(minutes: 5)}) {
    _timer?.cancel();
    _timer = Timer.periodic(interval, (_) {
      if (_session.isSignedIn) unawaited(syncNow());
    });
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    _debounce?.cancel();
    _debounce = null;
  }

  @override
  void dispose() {
    stop();
    _session.removeListener(_onSessionChanged);
    _repository.removeListener(_onRepositoryChanged);
    super.dispose();
  }

  Future<void>? _signInWork;

  /// The account work a sign-in started. The screen does not wait for it;
  /// tests and anything that needs the end state can.
  Future<void> get signInWork => _signInWork ?? Future<void>.value();

  Future<void> _adoptAndSync() async {
    await _adoptAccount();
    await syncNow();
  }

  /// Signs in, then binds the local copy to the account and syncs once.
  Future<void> signIn({required String email, required String password}) async {
    await _session.signIn(email: email, password: password);
    // The sign-in screen closes as soon as the session exists. Binding the
    // local copy and the first sync follow in the background, where the chip
    // reports them, instead of holding the screen on a slow connection.
    _signInWork = _adoptAndSync();
  }

  Future<void> register({
    required String email,
    required String password,
  }) async {
    await _session.register(email: email, password: password);
    _signInWork = _adoptAndSync();
  }

  /// Signs out and removes the local copy, which is what the confirmation says
  /// it will do.
  Future<void> signOut() async {
    stop();
    await _session.signOut();
    // The sync cursor and the last-seen timestamps belong to the account that
    // just left; leaving them behind would make the next sign-in resume from
    // a stranger's cursor.
    await _stateStore.clear();
    await _cache.clear();
    _applyingRemote = true;
    try {
      await _repository.clearLocalCopy();
    } finally {
      _applyingRemote = false;
    }
    _emit(const SyncStatus());
  }

  /// One run of the loop. A second call while a run is in flight joins it
  /// instead of starting a competing one.
  Future<void> syncNow() {
    if (!_session.isSignedIn) {
      _emit(const SyncStatus());
      return Future<void>.value();
    }
    final running = _running;
    if (running != null) return running;
    late final Future<void> future;
    future = _run().whenComplete(() {
      if (identical(_running, future)) _running = null;
    });
    _running = future;
    return future;
  }

  Future<void> _run() async {
    _emit(SyncStatus(
      phase: SyncPhase.syncing,
      lastSyncedAt: _status.lastSyncedAt,
      pendingCount: _status.pendingCount,
    ));

    var conflicts = 0;
    final rejected = <String>[];
    try {
      final user = _session.user;
      if (user == null) {
        _emit(const SyncStatus());
        return;
      }

      var state = await _stateStore.load();
      if (state.ownerUserId != user.id) {
        if (state.ownerUserId != null) {
          // Rows stamped with another account: never mix them, even if the
          // account switch did not go through the sign-in screen.
          await _cache.clear();
          await _replaceLocal(const <Task>[]);
        }
        state = await _cache.bindTo(userId: user.id, email: user.email);
      }

      // 1. Pull everything above the cursor, page by page.
      var hasMore = true;
      while (hasMore) {
        final page = await _session.authorized(
          (token) => _api.pull(accessToken: token, cursor: state.cursor),
        );
        final plan = _engine.applyPull(
          local: _repository.tasks,
          state: state,
          page: page,
        );
        await _applyPlan(plan);
        state = plan.state;
        await _stateStore.save(state);
        hasMore = page.hasMore;
      }

      // 2. Deletes that happened here.
      for (final id in _engine.pendingDeletes(
        local: _repository.tasks,
        state: state,
      )) {
        try {
          await _session.authorized(
            (token) => _api.deleteTask(accessToken: token, id: id),
          );
        } on CloudException catch (error) {
          // Already gone on the server: the outcome is the same.
          if (error.kind != CloudErrorKind.notFound) rethrow;
        }
        state = _engine.applyDelete(state: state, id: id).state;
        await _stateStore.save(state);
      }

      // 3. Changed rows, in batches the server accepts.
      var pending = _engine.pendingPush(
        local: _repository.tasks,
        state: state,
      );
      while (pending.isNotEmpty) {
        final batch = pending.take(HttpCloudApi.maxBatch).toList();
        final sent = <String, Task>{for (final task in batch) task.id: task};
        final result = await _session.authorized(
          (token) => _api.push(
            accessToken: token,
            tasks: <CloudTask>[for (final task in batch) CloudTask(task: task)],
          ),
        );
        final plan = _engine.applyPush(
          local: _repository.tasks,
          state: state,
          result: result,
          pushed: sent,
        );
        await _applyPlan(plan);
        state = plan.state;
        await _stateStore.save(state);
        conflicts += plan.conflicts;
        rejected.addAll(plan.rejected);

        final next = _engine.pendingPush(
          local: _repository.tasks,
          state: state,
        );
        // Refused rows stay pending. Stop instead of sending them again in a
        // loop, and report why they were refused.
        if (next.length >= pending.length) break;
        pending = next;
      }

      state = state.copyWith(lastSyncedAt: _clock.now());
      await _stateStore.save(state);

      final stillPending = _engine.pendingPush(
        local: _repository.tasks,
        state: state,
      );
      if (rejected.isEmpty) {
        _emit(SyncStatus(
          phase: SyncPhase.idle,
          lastSyncedAt: state.lastSyncedAt,
          pendingCount: stillPending.length,
          conflicts: conflicts,
        ));
      } else {
        _emit(SyncStatus(
          phase: SyncPhase.error,
          failure: SyncFailure.rejected,
          detail: rejected.first,
          lastSyncedAt: state.lastSyncedAt,
          pendingCount: stillPending.length,
          conflicts: conflicts,
        ));
      }
    } on CloudException catch (error) {
      _emit(_statusFromException(error, conflicts: conflicts));
    } on Object catch (error) {
      _emit(SyncStatus(
        phase: SyncPhase.error,
        failure: SyncFailure.unknown,
        detail: '$error',
        lastSyncedAt: _status.lastSyncedAt,
        pendingCount: _status.pendingCount,
        conflicts: conflicts,
      ));
    }
  }

  SyncStatus _statusFromException(CloudException error, {int conflicts = 0}) {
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
      lastSyncedAt: _status.lastSyncedAt,
      pendingCount: _status.pendingCount,
      conflicts: conflicts,
    );
  }

  Future<void> _applyPlan(SyncPlan plan) async {
    await _replaceLocal(plan.tasks);
  }

  Future<void> _replaceLocal(List<Task> tasks) async {
    _applyingRemote = true;
    try {
      await _repository.replaceFromSync(tasks);
    } finally {
      _applyingRemote = false;
    }
  }

  Future<void> _adoptAccount() async {
    final user = _session.user;
    if (user == null) return;
    final current = await _stateStore.load();
    if (current.ownerUserId != null && current.ownerUserId != user.id) {
      await _cache.clear();
      await _replaceLocal(const <Task>[]);
    }
    final bound = await _cache.bindTo(userId: user.id, email: user.email);
    _emit(_status.copyWith(
      pendingCount: _engine.pendingPush(
        local: _repository.tasks,
        state: bound,
      ).length,
    ));
  }

  void _onSessionChanged() {
    if (_session.isSignedIn) {
      if (_status.phase == SyncPhase.signedOut) {
        _emit(_status.copyWith(phase: SyncPhase.idle, failure: null));
      }
      return;
    }
    if (_status.phase != SyncPhase.signedOut) {
      _emit(_status.copyWith(phase: SyncPhase.signedOut));
    }
  }

  void _onRepositoryChanged() {
    if (_applyingRemote || _running != null || !_session.isSignedIn) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 3), () {
      if (_session.isSignedIn) unawaited(syncNow());
    });
  }

  void _emit(SyncStatus status) {
    _status = status;
    notifyListeners();
  }
}
