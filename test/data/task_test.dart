import 'package:flutter_test/flutter_test.dart';
import 'package:todo_tasks/core/utils/date_x.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';

import '../helpers.dart';

void main() {
  group('Task', () {
    test('round trips through JSON with every field intact', () {
      final task = makeTask(
        id: 'abc',
        title: 'مراجعة العرض',
        notes: 'with the team',
        scheduled: DateTime(2026, 12, 8),
        due: DateTime(2026, 12, 10),
        status: TaskStatus.inProgress,
        priority: TaskPriority.high,
        tags: <String>['work', 'عرض'],
        checklist: const <ChecklistItem>[
          ChecklistItem(id: 'c1', text: 'draft', done: true),
          ChecklistItem(id: 'c2', text: 'send'),
        ],
        completedAt: DateTime(2026, 12, 9, 14, 30),
        archivedAt: DateTime(2026, 12, 11, 9),
        sortIndex: 4,
      );

      final restored = Task.fromJson(task.toJson());

      expect(restored, task);
      expect(restored.scheduledDate, DateTime(2026, 12, 8));
      expect(restored.dueDate, DateTime(2026, 12, 10));
      expect(restored.tags, <String>['work', 'عرض']);
      expect(restored.checklist.length, 2);
      expect(restored.checklist.first.done, isTrue);
      expect(restored.completedAt, DateTime(2026, 12, 9, 14, 30));
      expect(restored.archivedAt, DateTime(2026, 12, 11, 9));
    });

    test('keeps timestamps in local time, so a finished task stays on its '
        'own day', () {
      // The file and the cloud carry UTC; the views put a task in a day by the
      // local calendar. 00:30 on the 9th here is still the 9th, not the 8th as
      // UTC would read it, so the round trip must not leave a UTC stamp behind.
      final task = makeTask(completedAt: DateTime(2026, 12, 9, 0, 30));

      final restored = Task.fromJson(task.toJson());

      expect(restored.completedAt!.isUtc, isFalse);
      expect(restored.completedAt, DateTime(2026, 12, 9, 0, 30));
      expect(DateX.dateOnly(restored.completedAt!), DateTime(2026, 12, 9));
    });

    test('rejects a task with no id or no title', () {
      expect(
        () => Task.fromJson(<String, Object?>{'title': 'no id'}),
        throwsFormatException,
      );
      expect(
        () => Task.fromJson(<String, Object?>{'id': 'x'}),
        throwsFormatException,
      );
    });

    test('unknown status and priority fall back instead of throwing', () {
      final task = Task.fromJson(<String, Object?>{
        'id': 'x',
        'title': 'x',
        'status': 'someday',
        'priority': 'urgent',
        'createdAt': '2026-12-01T08:00:00.000',
      });
      expect(task.status, TaskStatus.notStarted);
      expect(task.priority, TaskPriority.none);
    });

    test('is active only while it is open and not archived', () {
      expect(makeTask().isActive, isTrue);
      expect(makeTask(status: TaskStatus.inProgress).isActive, isTrue);
      expect(makeTask(status: TaskStatus.done).isActive, isFalse);
      expect(makeTask(status: TaskStatus.cancelled).isActive, isFalse);
      expect(makeTask(archivedAt: DateTime(2026, 12, 2)).isActive, isFalse);
    });

    test('counts the checklist steps that are done', () {
      final task = makeTask(
        checklist: const <ChecklistItem>[
          ChecklistItem(id: 'a', text: 'one', done: true),
          ChecklistItem(id: 'b', text: 'two'),
          ChecklistItem(id: 'c', text: 'three', done: true),
        ],
      );
      expect(task.checklistDone, 2);
      expect(task.hasChecklist, isTrue);
    });

    test('copyWith can clear a date', () {
      final task = makeTask(scheduled: DateTime(2026, 12, 8));
      expect(task.copyWith(clearScheduledDate: true).scheduledDate, isNull);
      expect(
        task.copyWith(scheduledDate: DateTime(2026, 12, 9)).scheduledDate,
        DateTime(2026, 12, 9),
      );
      // Clearing one date leaves the other alone.
      final both = makeTask(
        scheduled: DateTime(2026, 12, 8),
        due: DateTime(2026, 12, 9),
      );
      expect(
        both.copyWith(clearDueDate: true).scheduledDate,
        DateTime(2026, 12, 8),
      );
    });

    test(
      'placedOn prefers the scheduled day and falls back to the due date',
      () {
        expect(
          makeTask(
            scheduled: DateTime(2026, 12, 8),
            due: DateTime(2026, 12, 9),
          ).placedOn,
          DateTime(2026, 12, 8),
        );
        expect(
          makeTask(due: DateTime(2026, 12, 9)).placedOn,
          DateTime(2026, 12, 9),
        );
        expect(makeTask().placedOn, isNull);
      },
    );
  });
}
