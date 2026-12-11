part of 'sync_controller.dart';

/// The account side: signing in, registering, signing out, adopting a session.

Future<void> _actSignIn(SyncController a, String email, String password) async {
    await a._session.signIn(email: email, password: password);
    // The sign-in screen closes as soon as the session exists. Binding the
    // local copy and the first sync follow in the background, where the chip
    // reports them, instead of holding the screen on a slow connection.
    a._signInWork = a._adoptAndSync();
  }

Future<void> _actRegister(SyncController a, String email, String password) async {
    await a._session.register(email: email, password: password);
    a._signInWork = a._adoptAndSync();
  }

Future<void> _actSignOut(SyncController a) async {
    a.stop();
    await a._session.signOut();
    // The sync cursor and the last-seen timestamps belong to the account that
    // just left; leaving them behind would make the next sign-in resume from
    // a stranger's cursor.
    await a._stateStore.clear();
    await a._cache.clear();
    a._applyingRemote = true;
    try {
      await a._repository.clearLocalCopy();
    } finally {
      a._applyingRemote = false;
    }
    a._emit(const SyncStatus());
  }

Future<void> _act_adoptAndSync(SyncController a) async {
    await a._adoptAccount();
    await a.syncNow();
  }

Future<void> _act_adoptAccount(SyncController a) async {
    final user = a._session.user;
    if (user == null) return;
    final current = await a._stateStore.load();
    if (current.ownerUserId != null && current.ownerUserId != user.id) {
      await a._cache.clear();
      await a._replaceLocal(const <Task>[]);
    }
    final bound = await a._cache.bindTo(userId: user.id, email: user.email);
    a._emit(a._status.copyWith(
      pendingCount: a._engine.pendingPush(
        local: a._repository.tasks,
        state: bound,
      ).length,
    ));
  }

void _act_onSessionChanged(SyncController a) {
    if (a._session.isSignedIn) {
      if (a._status.phase == SyncPhase.signedOut) {
        a._emit(a._status.copyWith(phase: SyncPhase.idle, failure: null));
      }
      return;
    }
    if (a._status.phase != SyncPhase.signedOut) {
      a._emit(a._status.copyWith(phase: SyncPhase.signedOut));
    }
  }
