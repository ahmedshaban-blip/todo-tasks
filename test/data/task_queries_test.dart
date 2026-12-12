import 'package:flutter_test/flutter_test.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/domain/task_queries.dart';

import '../helpers.dart';

void main() {
  // A Tuesday.
  final today = DateTime(2026, 12, 8);

  final overdue = makeTask(
    id: 'overdue',
    title: 'Send the invoice',
    due: DateTime(2026, 12, 5),
    sortIndex: 1,
  );
  final todayScheduled = makeTask(
    id: 'today-scheduled',
    title: 'Call the bank',
    scheduled: DateTime(2026, 12, 8),
    sortIndex: 2,
  );
  final todayDue = makeTask(
    id: 'today-due',
    title: 'اشتري لبن',
    due: DateTime(2026, 12, 8),
    priority: TaskPriority.high,
    sortIndex: 3,
  );
  final tomorrow = makeTask(
    id: 'tomorrow',
    title: 'Review the deck',
    scheduled: DateTime(2026, 12, 9),
    sortIndex: 4,
  );
  final nextWeek = makeTask(
    id: 'next-week',
    title: 'Dentist',
    due: DateTime(2026, 12, 15),
    sortIndex: 5,
  );
  final done = makeTask(
    id: 'done',
    title: 'سيارة',
    status: TaskStatus.done,
    completedAt: DateTime(2026, 12, 7, 18),
  );
  final cancelled = makeTask(
    id: 'cancelled',
    title: 'Old plan',
    status: TaskStatus.cancelled,
    completedAt: DateTime(2026, 12, 6, 12),
  );
  final archived = makeTask(
    id: 'archived',
    title: 'Filed away',
    status: TaskStatus.done,
    completedAt: DateTime(2026, 12, 1),
    archivedAt: DateTime(2026, 12, 3, 10),
  );

  final all = <Task>[
    overdue,
    todayScheduled,
    todayDue,
    tomorrow,
    nextWeek,
    done,
    cancelled,
    archived,
  ];

  List<String> ids(List<Task> tasks) => <String>[
    for (final task in tasks) task.id,
  ];

  group('views', () {
    test('today holds what is scheduled or due today, and what is late', () {
      final result = TaskQueries.forView(TaskView.today, all, today);
      expect(ids(result).toSet(), <String>{
        'overdue',
        'today-scheduled',
        'today-due',
      });
      // Late work first, then priority.
      expect(result.first.id, 'overdue');
    });

    test('upcoming holds only future work, earliest day first', () {
      final result = TaskQueries.forView(TaskView.upcoming, all, today);
      expect(ids(result), <String>['tomorrow', 'next-week']);
    });

    test('overdue holds only late work, oldest first', () {
      final result = TaskQueries.forView(TaskView.overdue, all, today);
      expect(ids(result), <String>['overdue']);
      expect(TaskQueries.daysLate(overdue, today), 3);
      expect(TaskQueries.daysLate(tomorrow, today), 0);
    });

    test('completed holds done and cancelled, newest finish first', () {
      final result = TaskQueries.forView(TaskView.completed, all, today);
      expect(ids(result), <String>['done', 'cancelled']);
    });

    test('archived holds only archived tasks', () {
      final result = TaskQueries.forView(TaskView.archived, all, today);
      expect(ids(result), <String>['archived']);
    });

    test('counts match the views', () {
      final counts = TaskQueries.counts(all, today);
      expect(counts.today, 3);
      expect(counts.upcoming, 2);
      expect(counts.overdue, 1);
      expect(counts.completed, 2);
      expect(counts.archived, 1);
      expect(counts.of(TaskView.today), 3);
    });
  });

  group('grouping', () {
    test('upcoming is grouped by day, ascending', () {
      final tasks = TaskQueries.forView(TaskView.upcoming, all, today);
      final groups = TaskQueries.group(TaskView.upcoming, tasks, today);
      expect(groups.length, 2);
      expect(groups.first.day, DateTime(2026, 12, 9));
      expect(groups.last.day, DateTime(2026, 12, 15));
    });

    test('completed is grouped by the day it was finished, newest first', () {
      final tasks = TaskQueries.forView(TaskView.completed, all, today);
      final groups = TaskQueries.group(TaskView.completed, tasks, today);
      expect(groups.first.day, DateTime(2026, 12, 7));
      expect(groups.last.day, DateTime(2026, 12, 6));
    });

    test('today is one group with no heading day of its own', () {
      final tasks = TaskQueries.forView(TaskView.today, all, today);
      final groups = TaskQueries.group(TaskView.today, tasks, today);
      expect(groups.length, 1);
      expect(groups.single.tasks.length, 3);
    });
  });

  group('search', () {
    test('finds Arabic text ignoring diacritics and letter forms', () {
      expect(ids(TaskQueries.search(all, 'لبن')), <String>['today-due']);
      expect(ids(TaskQueries.search(all, 'لَبِن')), <String>['today-due']);
      // ة and ه are the same letter for searching.
      expect(ids(TaskQueries.search(all, 'سياره')), <String>['done']);
    });

    test('searches notes and tags as well as titles', () {
      final withNotes = makeTask(
        id: 'notes',
        title: 'Something',
        notes: 'remember the milk',
        tags: <String>['shopping'],
      );
      expect(TaskQueries.search(<Task>[withNotes], 'milk').length, 1);
      expect(TaskQueries.search(<Task>[withNotes], 'shop').length, 1);
    });

    test('an empty query finds nothing', () {
      expect(TaskQueries.search(all, '   '), isEmpty);
    });

    test('includes archived and finished tasks', () {
      expect(ids(TaskQueries.search(all, 'Filed')), <String>['archived']);
    });
  });

  test('priority decides the order inside a day', () {
    final low = makeTask(id: 'low', priority: TaskPriority.low, sortIndex: 1);
    final high = makeTask(
      id: 'high',
      priority: TaskPriority.high,
      sortIndex: 9,
    );
    final none = makeTask(id: 'none', sortIndex: 2);
    final sorted = <Task>[low, high, none]..sort(TaskQueries.compare);
    expect(ids(sorted), <String>['high', 'low', 'none']);
  });
}
