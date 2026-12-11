part of 'sync_controller.dart';

/// One sync round: push what is local, pull what is remote, settle the result.

Future<void> _act_run(SyncController a) async {
    a._emit(SyncStatus(
      phase: SyncPhase.syncing,
      lastSyncedAt: a._status.lastSyncedAt,
      pendingCount: a._status.pendingCount,
    ));

    var conflicts = 0;
    final rejected = <String>[];
    try {
      final user = a._session.user;
      if (user == null) {
        a._emit(const SyncStatus());
        return;
      }

      var state = await a._stateStore.load();
      if (state.ownerUserId != user.id) {
        if (state.ownerUserId != null) {
          // Rows stamped with another account: never mix them, even if the
          // account switch did not go through the sign-in screen.
          await a._cache.clear();
          await a._replaceLocal(const <Task>[]);
        }
        state = await a._cache.bindTo(userId: user.id, email: user.email);
      }

      // 1. Pull everything above the cursor, page by page.
      var hasMore = true;
      while (hasMore) {
        final page = await a._session.authorized(
          (token) => a._api.pull(accessToken: token, cursor: state.cursor),
        );
        final plan = a._engine.applyPull(
          local: a._repository.tasks,
          state: state,
          page: page,
        );
        await a._applyPlan(plan);
        state = plan.state;
        await a._stateStore.save(state);
        hasMore = page.hasMore;
      }

      // 2. Deletes that happened here.
      for (final id in a._engine.pendingDeletes(
        local: a._repository.tasks,
        state: state,
      )) {
        try {
          await a._session.authorized(
            (token) => a._api.deleteTask(accessToken: token, id: id),
          );
        } on CloudException catch (error) {
          // Already gone on the server: the outcome is the same.
          if (error.kind != CloudErrorKind.notFound) rethrow;
        }
        state = a._engine.applyDelete(state: state, id: id).state;
        await a._stateStore.save(state);
      }

      // 3. Changed rows, in batches the server accepts.
      var pending = a._engine.pendingPush(
        local: a._repository.tasks,
        state: state,
      );
      while (pending.isNotEmpty) {
        final batch = pending.take(HttpCloudApi.maxBatch).toList();
        final sent = <String, Task>{for (final task in batch) task.id: task};
        final result = await a._session.authorized(
          (token) => a._api.push(
            accessToken: token,
            tasks: <CloudTask>[for (final task in batch) CloudTask(task: task)],
          ),
        );
        final plan = a._engine.applyPush(
          local: a._repository.tasks,
          state: state,
          result: result,
          pushed: sent,
        );
        await a._applyPlan(plan);
        state = plan.state;
        await a._stateStore.save(state);
        conflicts += plan.conflicts;
        rejected.addAll(plan.rejected);

        final next = a._engine.pendingPush(
          local: a._repository.tasks,
          state: state,
        );
        // Refused rows stay pending. Stop instead of sending them again in a
        // loop, and report why they were refused.
        if (next.length >= pending.length) break;
        pending = next;
      }

      state = state.copyWith(lastSyncedAt: a._clock.now());
      await a._stateStore.save(state);

      final stillPending = a._engine.pendingPush(
        local: a._repository.tasks,
        state: state,
      );
      if (rejected.isEmpty) {
        a._emit(SyncStatus(
          phase: SyncPhase.idle,
          lastSyncedAt: state.lastSyncedAt,
          pendingCount: stillPending.length,
          conflicts: conflicts,
        ));
      } else {
        a._emit(SyncStatus(
          phase: SyncPhase.error,
          failure: SyncFailure.rejected,
          detail: rejected.first,
          lastSyncedAt: state.lastSyncedAt,
          pendingCount: stillPending.length,
          conflicts: conflicts,
        ));
      }
    } on CloudException catch (error) {
      a._emit(a._statusFromException(error, conflicts: conflicts));
    } on Object catch (error) {
      a._emit(SyncStatus(
        phase: SyncPhase.error,
        failure: SyncFailure.unknown,
        detail: '$error',
        lastSyncedAt: a._status.lastSyncedAt,
        pendingCount: a._status.pendingCount,
        conflicts: conflicts,
      ));
    }
  }
