import 'dart:convert';

import 'package:todo_tasks/features/tasks/domain/entities/task.dart';

/// The on-disk shape of the task file. Versioned so a future version can
/// migrate instead of guessing, and tolerant of a bare JSON array so a file
/// exported by hand still imports.
class TaskCodec {
  const TaskCodec._();

  static const int schemaVersion = 1;

  static String encode(List<Task> tasks, {DateTime? savedAt}) {
    return const JsonEncoder.withIndent('  ').convert(<String, Object?>{
      'app': 'Todo Tasks',
      'schemaVersion': schemaVersion,
      'savedAt': (savedAt ?? DateTime.now()).toIso8601String(),
      'tasks': <Object?>[for (final task in tasks) task.toJson()],
    });
  }

  static List<Task> decode(String source) {
    if (source.trim().isEmpty) {
      throw const FormatException('The file is empty.');
    }
    final Object? data;
    try {
      data = jsonDecode(source);
    } on FormatException {
      throw const FormatException('The file is not valid JSON.');
    }
    if (data is List) {
      return <Task>[
        for (final entry in data)
          if (entry is Map) Task.fromJson(entry.cast<String, Object?>()),
      ];
    }
    if (data is Map) {
      final map = data.cast<String, Object?>();
      final version = map['schemaVersion'];
      if (version is num && version > schemaVersion) {
        throw FormatException(
          'This file was written by a newer version of Todo Tasks '
          '(format ${version.toInt()}).',
        );
      }
      final tasks = map['tasks'];
      if (tasks is! List) {
        throw const FormatException('The file has no task list.');
      }
      return <Task>[
        for (final entry in tasks)
          if (entry is Map) Task.fromJson(entry.cast<String, Object?>()),
      ];
    }
    throw const FormatException('This is not a Todo Tasks file.');
  }

  static DateTime? savedAt(String source) {
    try {
      final data = jsonDecode(source);
      if (data is Map) {
        return DateTime.tryParse((data['savedAt'] as String?) ?? '');
      }
    } on FormatException {
      return null;
    }
    return null;
  }
}
