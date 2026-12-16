import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:todo_tasks/core/services/clock.dart';
import 'package:todo_tasks/features/tasks/data/datasources/task_store.dart';
import 'package:todo_tasks/features/tasks/data/repositories/task_repository.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';

/// A store that can be told to fail, so the queue behind it can be tested for
/// the thing that matters: one failure must not stop every later save.
class FlakyStore extends TaskStore {
  FlakyStore({required super.dataDir, required super.clock});

  bool failing = false;
  int saves = 0;

  @override
  Future<void> save(List<Task> tasks) async {
    saves++;
    if (failing) throw const FileSystemException('the disk said no');
    return super.save(tasks);
  }
}

void main() {
  late Directory dir;
  late FixedClock clock;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('todo_write_queue');
    clock = FixedClock(DateTime(2026, 12, 15, 21, 30));
  });

  tearDown(() async {
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  test('a failed save is reported, and the next save still happens', () async {
    final store = FlakyStore(dataDir: dir, clock: clock);
    final repo = TaskRepository(store: store, clock: clock, random: Random(7));
    await repo.load();
    final task = await repo.add(title: 'Call the bank');

    store.failing = true;
    await repo.update(task.copyWith(notes: 'while the disk refused'));
    expect(repo.lastError, isNotNull);

    store.failing = false;
    await repo.update(task.copyWith(notes: 'after the disk came back'));
    expect(store.saves, 3);

    final reopened = TaskRepository(
      store: TaskStore(dataDir: dir, clock: clock),
      clock: clock,
      random: Random(8),
    );
    await reopened.load();
    expect(reopened.byId(task.id)!.notes, 'after the disk came back');
  });
}
