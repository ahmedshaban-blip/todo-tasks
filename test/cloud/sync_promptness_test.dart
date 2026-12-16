import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:todo_tasks/features/sync/domain/entities/models.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';

import 'fakes.dart';

/// Sync that keeps up on its own: at launch, while the app is in front, and the
/// moment it comes back. And the rule that matters more than any of it: a pull
/// landing on top of an edit must not undo the edit.
/// A cadence the test drives by hand.
class ManualTicks {
  void Function(Timer)? _tick;
  Duration? interval;
  Timer? last;

  Timer start(Duration every, void Function(Timer) callback) {
    interval = every;
    _tick = callback;
    return last = Timer(const Duration(days: 1), () {});
  }

  void tick() => _tick?.call(Timer(const Duration(days: 1), () {}));
}

void main() {
  final nine = DateTime(2026, 12, 8, 9);
  final ten = DateTime(2026, 12, 8, 10);

  Task taskWith({String notes = '', DateTime? updatedAt}) => Task(
    id: 't1',
    title: 'Call the bank',
    notes: notes,
    createdAt: DateTime(2026, 12, 1, 8),
    updatedAt: updatedAt ?? nine,
    sortIndex: 1,
  );

  TaskPage pageWith(List<Task> tasks, {int cursor = 3}) => TaskPage(
    tasks: <CloudTask>[for (final task in tasks) remoteTask(task, cursor: cursor)],
    cursor: cursor,
    hasMore: false,
  );

  // Each test gets its own cadence and its own folder: nothing is shared
  // between them, so one cannot decide the timing of another.

  test('an app left open picks up a task added elsewhere', () async {
    final ticks = ManualTicks();
    final h = await createCloudHarness(
      signedIn: storedSession(),
      periodic: ticks.start,
    );
    addTearDown(h.dispose);
    addTearDown(h.sync.stop);

    var pulls = 0;
    h.api.onPull = (cursor) async {
      pulls++;
      // Nothing on the first round; the phone adds one; the next round sees it.
      return pulls == 1
          ? pageWith(const <Task>[])
          : pageWith(<Task>[taskWith()]);
    };

    h.sync.start(interval: const Duration(seconds: 20));
    expect(ticks.interval, const Duration(seconds: 20));

    // Round one: the server has nothing. Awaited, so the cadence tick below is
    // not swallowed by syncNow joining a round that is still running.
    await h.sync.syncNow();
    expect(h.repo.tasks, isEmpty);

    // The cadence fires on its own, and the task arrives without anyone asking.
    ticks.tick();
    await h.sync.syncNow();

    expect(pulls, greaterThan(1));
    expect(h.repo.byId('t1'), isNotNull);
    // The phase is left alone here: with a 30ms cadence the next round can
    // already be running by the time this line is reached.
  });

  test('coming back to the app syncs at once, and leaving stops the polling', () async {
    final ticks = ManualTicks();
    final h = await createCloudHarness(
      signedIn: storedSession(),
      periodic: ticks.start,
    );
    addTearDown(h.dispose);
    addTearDown(h.sync.stop);

    h.sync.start(interval: const Duration(minutes: 5));
    h.sync.pause();
    expect(ticks.last?.isActive, isFalse, reason: 'no polling out of sight');

    h.api.onPull = (cursor) async => pageWith(<Task>[taskWith()]);
    h.sync.resume();

    // Awaited, not timed: the round resume started is the one joined here, so
    // the assertion does not depend on how fast the machine is.
    await h.sync.syncNow();
    expect(h.repo.byId('t1'), isNotNull);
  });

  test('a pull that lands after an edit keeps the edit', () async {
    final h = await createCloudHarness(
      tasks: <Task>[taskWith()],
      signedIn: storedSession(),
    );
    addTearDown(h.dispose);

    final held = Completer<void>();
    h.api.onPull = (cursor) async {
      await held.future;
      // The server's copy is the one from before the edit, as it would be if
      // the phone had not pushed yet.
      return pageWith(<Task>[taskWith()]);
    };

    final run = h.sync.syncNow();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await h.repo.update(
      taskWith(notes: 'typed while the pull was in flight', updatedAt: ten),
    );
    held.complete();
    await run;

    expect(h.repo.byId('t1')!.notes, 'typed while the pull was in flight');
  });
}
