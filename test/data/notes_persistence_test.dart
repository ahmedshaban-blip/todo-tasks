import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:todo_tasks/core/services/clock.dart';
import 'package:todo_tasks/features/tasks/data/datasources/task_store.dart';
import 'package:todo_tasks/features/tasks/data/models/task_codec.dart';
import 'package:todo_tasks/features/tasks/data/repositories/task_repository.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/presentation/task_draft.dart';

/// The save path a person actually uses, on a real clock and a real folder:
/// the editor hands back a draft, the shell copies it onto the task, the
/// repository writes it, and the next launch reads it back.
///
/// The widget tests cannot cover this: their clock stops real file work, so a
/// write that never lands still looks like a pass there.
void main() {
  late Directory dir;
  late FixedClock clock;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('todo_notes_round_trip');
    clock = FixedClock(DateTime(2026, 12, 15, 21, 30));
  });

  tearDown(() async {
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  TaskStore storeOn() => TaskStore(dataDir: dir, clock: clock);

  Future<TaskRepository> openRepository() async {
    final repo = TaskRepository(
      store: storeOn(),
      clock: clock,
      random: Random(7),
    );
    await repo.load();
    return repo;
  }

  /// Exactly what `_actOpenEditor` in app_shell_task_actions.dart does with
  /// what the dialog hands back.
  Future<void> saveDraft(TaskRepository repo, Task task, TaskDraft draft) {
    return repo.update(
      task.copyWith(
        title: draft.title,
        notes: draft.notes,
        scheduledDate: draft.scheduledDate,
        clearScheduledDate: draft.scheduledDate == null,
        dueDate: draft.dueDate,
        clearDueDate: draft.dueDate == null,
        status: draft.status,
        priority: draft.priority,
        tags: draft.tags,
        checklist: draft.checklist,
      ),
    );
  }

  test('every field the dialog edits is on disk after a restart', () async {
    final first = await openRepository();
    final task = await first.add(
      title: 'Call the bank',
      scheduledDate: DateTime(2026, 12, 15),
    );

    await saveDraft(
      first,
      task,
      TaskDraft(
        title: 'Call the bank about the transfer',
        notes: 'ask about the fee\nand the daily limit',
        scheduledDate: DateTime(2026, 12, 16),
        dueDate: DateTime(2026, 12, 18),
        status: TaskStatus.inProgress,
        priority: TaskPriority.high,
        tags: const <String>['money', 'bank'],
        checklist: <ChecklistItem>[
          ChecklistItem(id: 'c1', text: 'find the IBAN', done: true),
        ],
      ),
    );

    // A brand new store and repository on the same folder: a cold start.
    final reopened = await openRepository();
    final saved = reopened.byId(task.id)!;

    expect(saved.notes, 'ask about the fee\nand the daily limit');
    expect(saved.title, 'Call the bank about the transfer');
    expect(saved.scheduledDate, DateTime(2026, 12, 16));
    expect(saved.dueDate, DateTime(2026, 12, 18));
    expect(saved.status, TaskStatus.inProgress);
    expect(saved.priority, TaskPriority.high);
    expect(saved.tags, <String>['money', 'bank']);
    expect(saved.checklist.single.text, 'find the IBAN');
    expect(saved.checklist.single.done, isTrue);
  });

  test('a save killed before the rename leaves the previous copy intact', () async {
    final repo = await openRepository();
    final task = await repo.add(title: 'Buy milk');

    // The write reaches its temporary file, and the process dies there: the
    // rename never happens.
    await File('${dir.path}/tasks.json.tmp').writeAsString(
      TaskCodec.encode(<Task>[
        task.copyWith(notes: 'two litres'),
      ]),
    );

    final reopened = await openRepository();
    expect(reopened.byId(task.id)!.notes, isEmpty);
    expect(reopened.byId(task.id)!.title, 'Buy milk');
    expect(
      await File('${dir.path}/tasks.json.tmp').exists(),
      isTrue,
      reason: 'the unfinished write is left behind, and load ignores it',
    );
  });

  test('with the main file gone, the backup is the older copy', () async {
    final repo = await openRepository();
    final task = await repo.add(title: 'Buy milk');
    await repo.update(task.copyWith(notes: 'two litres'));

    // Two saves in, tasks.json.bak holds the version before the last write.
    final beforeNotes = TaskCodec.decode(
      await File('${dir.path}/tasks.json.bak').readAsString(),
    );
    expect(beforeNotes.single.notes, isEmpty);

    await File('${dir.path}/tasks.json').delete();
    final recovered = await openRepository();
    expect(recovered.byId(task.id)!.notes, isEmpty);
    expect(recovered.startupNotice, isNull);
  });
}
