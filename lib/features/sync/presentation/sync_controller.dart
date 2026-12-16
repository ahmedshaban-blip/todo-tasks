import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:todo_tasks/core/services/clock.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/domain/repositories/tasks_repository.dart';
import 'package:todo_tasks/features/sync/data/account_cache.dart';
import 'package:todo_tasks/features/sync/data/api.dart';
import 'package:todo_tasks/features/sync/domain/cloud_session.dart';
import 'package:todo_tasks/features/sync/domain/entities/models.dart';
import 'package:todo_tasks/features/sync/domain/sync_engine.dart';
import 'package:todo_tasks/features/sync/data/datasources/sync_state_store.dart';

part 'sync_run.dart';
part 'sync_account.dart';
part 'sync_apply.dart';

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

  bool get hasProblem => phase == SyncPhase.offline || phase == SyncPhase.error;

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
    required TasksRepository repository,
    required SyncStateStore stateStore,
    required AccountCache cache,
    Clock clock = const Clock(),
    SyncEngine engine = const SyncEngine(),
    Timer Function(Duration interval, void Function(Timer)) periodic =
        Timer.periodic,
  }) : _api = api,
       _session = session,
       _repository = repository,
       _stateStore = stateStore,
       _cache = cache,
       _clock = clock,
       _engine = engine,
       _periodic = periodic {
    _status = _session.isSignedIn
        ? const SyncStatus(phase: SyncPhase.idle)
        : const SyncStatus();
    _session.addListener(_onSessionChanged);
    _repositoryChanges = _repository.changes.listen(
      (_) => _onRepositoryChanged(),
    );
  }

  final CloudApi _api;
  final CloudSession _session;
  final TasksRepository _repository;
  final SyncStateStore _stateStore;
  final AccountCache _cache;
  final Clock _clock;
  final SyncEngine _engine;

  /// How a cadence is scheduled. The app uses [Timer.periodic]; a test hands in
  /// its own so the tick is something it decides, not something it waits for.
  final Timer Function(Duration interval, void Function(Timer)) _periodic;
  StreamSubscription<void>? _repositoryChanges;

  SyncStatus _status = const SyncStatus();
  Future<void>? _running;
  bool _applyingRemote = false;
  Timer? _timer;
  Timer? _debounce;

  /// How often a foreground app asks the server what changed. One small GET a
  /// round: 180 an hour, about 4,300 if it is left open all day, which is a few
  /// percent of the free plan's daily allowance.
  static const Duration defaultInterval = Duration(seconds: 20);

  /// The cadence the app asked for, and whether it asked at all, so a return
  /// from the background puts back exactly what was running before.
  Duration _interval = defaultInterval;
  bool _wantsTimer = false;

  SyncStatus get status => _status;

  /// Syncs on its own while signed in: every [interval], a few seconds after a
  /// local change, and at once when the app comes back to the front.
  void start({Duration interval = defaultInterval}) {
    _wantsTimer = true;
    _interval = interval;
    _timer?.cancel();
    _timer = _periodic(interval, (_) {
      if (_session.isSignedIn) unawaited(syncNow());
    });
  }

  /// The app is out of sight. A phone should not be woken to poll, and nothing
  /// on screen is waiting for an answer.
  void pause() {
    _timer?.cancel();
    _timer = null;
  }

  /// The app is in front again: ask once now, so what changed while it was away
  /// is here, and put the cadence back.
  void resume() {
    if (!_wantsTimer) return;
    start(interval: _interval);
    if (_session.isSignedIn) unawaited(syncNow());
  }

  void stop() {
    _wantsTimer = false;
    _timer?.cancel();
    _timer = null;
    _debounce?.cancel();
    _debounce = null;
  }

  @override
  void dispose() {
    stop();
    _session.removeListener(_onSessionChanged);
    _repositoryChanges?.cancel();
    super.dispose();
  }

  Future<void>? _signInWork;

  /// The account work a sign-in started. The screen does not wait for it;
  /// tests and anything that needs the end state can.
  Future<void> get signInWork => _signInWork ?? Future<void>.value();

  Future<void> _adoptAndSync() => _actAdoptAndSync(this);

  /// Signs in, then binds the local copy to the account and syncs once.
  Future<void> signIn({required String email, required String password}) =>
      _actSignIn(this, email, password);

  Future<void> register({required String email, required String password}) =>
      _actRegister(this, email, password);

  /// Signs out and removes the local copy, which is what the confirmation says
  /// it will do.
  Future<void> signOut() => _actSignOut(this);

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

  Future<void> _run() => _actRun(this);

  SyncStatus _statusFromException(CloudException error, {int conflicts = 0}) =>
      _actStatusFromException(this, error, conflicts);

  Future<void> _applyPlan(SyncPlan plan) => _actApplyPlan(this, plan);

  Future<void> _replaceLocal(List<Task> tasks) => _actReplaceLocal(this, tasks);

  Future<void> _adoptAccount() => _actAdoptAccount(this);

  void _onSessionChanged() => _actOnSessionChanged(this);

  void _onRepositoryChanged() => _actOnRepositoryChanged(this);

  void _notify() => notifyListeners();

  void _emit(SyncStatus status) => _actEmit(this, status);
}
