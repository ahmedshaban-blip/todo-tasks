import 'package:flutter_test/flutter_test.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/domain/task_queries.dart';
import 'package:todo_tasks/features/tasks/data/repositories/task_repository.dart';

import '../helpers.dart';

void main() {
  late TestHarness harness;
  late TaskRepository repo;

  final overdue = makeTask(
    id: 'overdue',
    title: 'Late thing',
    due: DateTime(2026, 12, 5),
    sortIndex: 1,
  );
  final todayTask = makeTask(
    id: 'today',
    title: 'Today thing',
    scheduled: DateTime(2026, 12, 8),
    sortIndex: 2,
  );
  final older = makeTask(
    id: 'older',
    title: 'Finished long ago',
    status: TaskStatus.done,
    completedAt: DateTime(2026, 11, 1, 10),
    sortIndex: 3,
  );

  setUp(() async {
    harness = await createHarness(
      tasks: <Task>[overdue, todayTask, older],
    );
    repo = harness.repo;
  });

  tearDown(() async {
    await harness.dispose();
  });

  test('starts with the seeded tasks and nothing to undo', () {
    expect(repo.tasks.length, 3);
    expect(repo.canUndo, isFalse);
    expect(repo.today, DateTime(2026, 12, 8));
  });

  test('a new task is saved and survives a reload', () async {
    final created = await repo.add(
      title: '  New task  ',
      scheduledDate: DateTime(2026, 12, 8, 15),
      tags: <String>['#work', 'work', ' '],
    );

    expect(created.title, 'New task');
    expect(created.scheduledDate, DateTime(2026, 12, 8));
    expect(created.tags, <String>['work']);
    expect(repo.tasks.length, 4);

    final reopened = TaskRepository(store: harness.store, clock: harness.clock);
    await reopened.load();
    expect(reopened.tasks.length, 4);
    expect(reopened.byId(created.id)?.title, 'New task');
  });

  test('marking done records when, and reopening clears it', () async {
    await repo.toggleDone('today');
    final done = repo.byId('today')!;
    expect(done.status, TaskStatus.done);
    expect(done.completedAt, isNotNull);

    await repo.toggleDone('today');
    final reopened = repo.byId('today')!;
    expect(reopened.status, TaskStatus.notStarted);
    expect(reopened.completedAt, isNull);
  });

  test('cancelling counts as finished but stays distinct from done', () async {
    await repo.setStatus('today', TaskStatus.cancelled);
    final task = repo.byId('today')!;
    expect(task.status, TaskStatus.cancelled);
    expect(task.isFinished, isTrue);
    expect(task.completedAt, isNotNull);
  });

  test('undo puts back a deleted task', () async {
    await repo.delete('today');
    expect(repo.byId('today'), isNull);

    await repo.undo();
    expect(repo.byId('today'), isNotNull);
    expect(repo.tasks.length, 3);
  });

  test('undo walks back more than one step', () async {
    await repo.delete('today');
    await repo.delete('overdue');
    expect(repo.tasks.length, 1);

    await repo.undo();
    expect(repo.tasks.length, 2);
    await repo.undo();
    expect(repo.tasks.length, 3);
    expect(repo.canUndo, isFalse);
  });

  test('archiving and restoring move a task in and out of the archive', () async {
    await repo.archive('today');
    expect(repo.byId('today')!.isArchived, isTrue);
    expect(
      TaskQueries.forView(TaskView.archived, repo.tasks, repo.today).length,
      1,
    );

    await repo.unarchive('today');
    expect(repo.byId('today')!.isArchived, isFalse);
  });

  test('moving a late task to a day clears the overdue state', () async {
    expect(
      TaskQueries.forView(TaskView.overdue, repo.tasks, repo.today).length,
      1,
    );

    await repo.moveToDay('overdue', repo.today);

    final moved = repo.byId('overdue')!;
    expect(moved.scheduledDate, DateTime(2026, 12, 8));
    expect(moved.dueDate, DateTime(2026, 12, 8));
    expect(
      TaskQueries.forView(TaskView.overdue, repo.tasks, repo.today),
      isEmpty,
    );
  });

  test('all late work can be moved to today at once', () async {
    final moved = await repo.moveAllOverdueToToday();
    expect(moved, 1);
    expect(repo.byId('overdue')!.dueDate, DateTime(2026, 12, 8));

    expect(await repo.moveAllOverdueToToday(), 0);
  });

  test('archiving completed work can be limited by age', () async {
    await repo.setStatus('today', TaskStatus.done);

    final archived = await repo.archiveCompleted(olderThanDays: 2);
    expect(archived, 1);
    expect(repo.byId('older')!.isArchived, isTrue);
    expect(repo.byId('today')!.isArchived, isFalse);
  });

  test('the auto-archive rule can be switched off', () async {
    expect(
      await repo.runAutoArchive(enabled: false, days: 1),
      0,
    );
    expect(
      await repo.runAutoArchive(enabled: true, days: 1),
      1,
    );
  });

  test('importing can merge without duplicating ids', () async {
    final incoming = <Task>[
      makeTask(id: 'today', title: 'Duplicate id'),
      makeTask(id: 'brand-new', title: 'Fresh'),
    ];

    final added = await repo.importTasks(incoming, replace: false);
    expect(added, 1);
    expect(repo.tasks.length, 4);
    expect(repo.byId('today')!.title, 'Today thing');
  });

  test('importing can replace everything', () async {
    final incoming = <Task>[makeTask(id: 'only', title: 'Only one')];
    final added = await repo.importTasks(incoming, replace: true);

    expect(added, 1);
    expect(repo.tasks.length, 1);
    expect(repo.tasks.single.title, 'Only one');
  });

  test('an update keeps the finish time when the task stays done', () async {
    await repo.setStatus('today', TaskStatus.done);
    final firstFinish = repo.byId('today')!.completedAt;

    final task = repo.byId('today')!;
    await repo.update(task.copyWith(title: 'Renamed'));

    expect(repo.byId('today')!.title, 'Renamed');
    expect(repo.byId('today')!.completedAt, firstFinish);
  });

  test('checklist steps can be added, ticked and removed', () async {
    await repo.addChecklistItem('today', 'step one');
    final item = repo.byId('today')!.checklist.single;
    expect(item.text, 'step one');
    expect(item.done, isFalse);

    await repo.setChecklistItem('today', item.id, true);
    expect(repo.byId('today')!.checklist.single.done, isTrue);

    await repo.removeChecklistItem('today', item.id);
    expect(repo.byId('today')!.checklist, isEmpty);
  });

  test('counts follow the data', () async {
    expect(repo.counts.today, 2);
    await repo.setStatus('today', TaskStatus.done);
    expect(repo.counts.today, 1);
    expect(repo.counts.completed, 2);
  });
}
