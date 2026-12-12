import 'package:meta/meta.dart';

import 'package:todo_tasks/features/sync/domain/entities/cloud_task.dart';

@immutable
class PushItemResult {
  const PushItemResult({
    required this.id,
    required this.applied,
    this.task,
    this.error,
    this.message,
  });

  final String? id;
  final bool applied;

  /// The stored copy on success, and the winning copy on a conflict.
  final CloudTask? task;
  final String? error;
  final String? message;

  factory PushItemResult.fromJson(Map<String, Object?> json) {
    final raw = json['task'];
    CloudTask? task;
    if (raw is Map) {
      try {
        task = CloudTask.fromJson(raw.cast<String, Object?>());
      } on FormatException {
        task = null;
      }
    }
    return PushItemResult(
      id: json['id'] as String?,
      applied: json['status'] == 'applied',
      task: task,
      error: json['error'] as String?,
      message: json['message'] as String?,
    );
  }
}

@immutable

class PushResult {
  const PushResult({required this.results, this.serverTime});

  final List<PushItemResult> results;
  final DateTime? serverTime;
}
