import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:todo_tasks/core/services/clock.dart';
import 'package:todo_tasks/features/tasks/data/datasources/task_store.dart';
import 'package:todo_tasks/features/tasks/data/repositories/task_repository.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';

/// A store that can hold one save open, so two saves can be in flight at once
/// and finish in the order the test chooses.
class GatedTaskStore extends TaskStore {
  GatedTaskStore({required super.dataDir, required super.clock});

  Completer<void>? gate;

  @override
  Future<void> save(List<Task> tasks) async {
    final held = gate;
    if (held != null) {
      gate = null;
      await held.future;
    }
    return super.save(tasks);
  }
}

void main() {
  late Directory dir;
  late FixedClock clock;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('todo_save_race');
    clock = FixedClock(DateTime(2026, 12, 15, 21, 30));
  });

  tearDown(() async {
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  test('when two saves overlap, the newest notes are what survives', () async {
    final store = GatedTaskStore(dataDir: dir, clock: clock);
    final repo = TaskRepository(store: store, clock: clock, random: Random(7));
    await repo.load();
    final task = await repo.add(title: 'Call the bank');

    // The first save is held open. The second one is a newer edit and lands
    // while the first is still in flight; then the first finishes.
    final gate = Completer<void>();
    store.gate = gate;
    final first = repo.update(task.copyWith(notes: 'first'));
    final second = repo.update(task.copyWith(notes: 'second'));
    // The held save is the older edit; the newer one is already waiting.
    gate.complete();
    await Future.wait(<Future<void>>[first, second]);

    expect(repo.byId(task.id)!.notes, 'second');

    final reopened = TaskRepository(
      store: TaskStore(dataDir: dir, clock: clock),
      clock: clock,
      random: Random(8),
    );
    await reopened.load();
    expect(
      reopened.byId(task.id)!.notes,
      'second',
      reason: 'the older save finished last and must not win the file',
    );
  });
}
