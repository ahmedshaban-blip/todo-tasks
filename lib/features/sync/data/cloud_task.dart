import 'package:flutter/foundation.dart';

import 'package:todo_tasks/features/tasks/domain/entities/task.dart';

@immutable
class CloudTask {
  const CloudTask({
    required this.task,
    this.deletedAt,
    this.cursor = 0,
    this.serverUpdatedAt,
  });

  final Task task;

  /// Set on a tombstone: the row was deleted, and the server keeps it so the
  /// delete can reach every device.
  final DateTime? deletedAt;

  /// The server's pull position for this row.
  final int cursor;

  /// When the server last wrote the row, from the server's clock.
  final DateTime? serverUpdatedAt;

  bool get isDeleted => deletedAt != null;

  /// The moment that decides a conflict: a tombstone's delete time when there
  /// is one, otherwise the task's own `updatedAt`.
  DateTime get effectiveUpdatedAt => deletedAt ?? task.updatedAt;

  int get updatedAtMillis => effectiveUpdatedAt.millisecondsSinceEpoch;

  Map<String, Object?> toWire() => <String, Object?>{
        ...task.toJson(),
        'deletedAt': deletedAt?.toUtc().toIso8601String(),
      };

  factory CloudTask.fromJson(Map<String, Object?> json) => CloudTask(
        task: Task.fromJson(json),
        deletedAt: DateTime.tryParse((json['deletedAt'] as String?) ?? ''),
        cursor: (json['cursor'] as num?)?.toInt() ?? 0,
        serverUpdatedAt:
            DateTime.tryParse((json['serverUpdatedAt'] as String?) ?? ''),
      );

  @override
  String toString() =>
      'CloudTask(${task.id}, cursor: $cursor${isDeleted ? ', deleted' : ''})';
}

/// One page of a pull.
@immutable

class TaskPage {
  const TaskPage({
    required this.tasks,
    required this.cursor,
    required this.hasMore,
    this.serverTime,
  });

  final List<CloudTask> tasks;

  /// Where the next pull starts. The server's number, never the client clock.
  final int cursor;
  final bool hasMore;
  final DateTime? serverTime;
}
