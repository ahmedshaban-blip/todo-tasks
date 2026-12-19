import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:todo_tasks/features/tasks/data/models/task_codec.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';

void main() {
  test('a row written before reminders and repeats reads as one-off, no alert',
      () {
    const old = <String, Object?>{
      'id': 't1',
      'title': 'Call the bank',
      'notes': '',
      'scheduledDate': '2026-12-08',
      'dueDate': null,
      'status': 'notStarted',
      'priority': 'none',
      'tags': <Object?>[],
      'checklist': <Object?>[],
      'createdAt': '2026-12-01T08:00:00.000Z',
      'updatedAt': '2026-12-01T08:00:00.000Z',
      'completedAt': null,
      'archivedAt': null,
      'sortIndex': 1,
    };
    final task = Task.fromJson(old);
    expect(task.reminderAt, isNull);
    expect(task.reminderOffsetMinutes, isNull);
    expect(task.recurrence, Recurrence.none);
    expect(task.seriesId, isNull);
    expect(task.recurrenceAnchor, isNull);
    expect(task.hasReminder, isFalse);
  });

  test('the new fields survive a round trip through the file', () {
    final task = Task(
      id: 't1',
      title: 'Water the plants',
      scheduledDate: DateTime(2026, 12, 8),
      reminderAt: DateTime(2026, 12, 8, 20).toUtc(),
      reminderOffsetMinutes: 20 * 60,
      recurrence: Recurrence.weekly,
      seriesId: 't1',
      recurrenceAnchor: DateTime(2026, 12, 8),
      createdAt: DateTime(2026, 12, 1, 8),
      updatedAt: DateTime(2026, 12, 1, 8),
    );
    final decoded = TaskCodec.decode(TaskCodec.encode(<Task>[task])).single;
    expect(decoded.reminderAt, task.reminderAt);
    expect(decoded.reminderAt!.isUtc, isTrue);
    expect(decoded.reminderOffsetMinutes, 20 * 60);
    expect(decoded.recurrence, Recurrence.weekly);
    expect(decoded.seriesId, 't1');
    expect(decoded.recurrenceAnchor, DateTime(2026, 12, 8));
    expect(decoded, task);
  });

  test('a reminder is stored in UTC, whatever zone wrote it', () {
    final local = DateTime(2026, 12, 8, 20, 15);
    final task = Task(
      id: 't1',
      title: 'Water',
      reminderAt: local.toUtc(),
      createdAt: local,
      updatedAt: local,
    );
    final json = task.toJson();
    expect(json['reminderAt'], local.toUtc().toIso8601String());
    expect((json['reminderAt']! as String).endsWith('Z'), isTrue);
  });

  test('an unknown repeat value falls back to one-off instead of throwing', () {
    final task = Task.fromJson(<String, Object?>{
      'id': 't1',
      'title': 'Task',
      'recurrence': 'yearly',
      'createdAt': '2026-12-01T08:00:00.000Z',
      'updatedAt': '2026-12-01T08:00:00.000Z',
    });
    expect(task.recurrence, Recurrence.none);
  });

  test('a file with the new fields still loads as schema version 1', () {
    final text = TaskCodec.encode(<Task>[
      Task(
        id: 't1',
        title: 'Task',
        recurrence: Recurrence.monthly,
        reminderAt: DateTime.utc(2026, 12, 9, 6),
        createdAt: DateTime.utc(2026, 12, 1),
        updatedAt: DateTime.utc(2026, 12, 1),
      ),
    ]);
    final root = jsonDecode(text) as Map<String, Object?>;
    expect(root['schemaVersion'], 1);
    expect(TaskCodec.decode(text).single.recurrence, Recurrence.monthly);
  });
}
