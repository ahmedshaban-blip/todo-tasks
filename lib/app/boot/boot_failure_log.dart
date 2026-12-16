import 'dart:io';

import 'package:path/path.dart' as p;

import 'package:todo_tasks/app/boot/boot_step.dart';
import 'package:todo_tasks/core/storage/app_paths.dart';

/// Keeps a failed start-up on disk, next to the tasks, so it can be read later
/// on a device with no debugger.
///
/// The screen shows the short version and names this file; the file holds the
/// whole stack. It is written best-effort: if the folder cannot be found, the
/// screen still has the step and the error's own words.
class BootFailureLog {
  const BootFailureLog._();

  static const String fileName = 'boot-failure.txt';

  /// Writes [failure] and returns the path, or null if it could not be written.
  ///
  /// [dataDir] is for tests; the app lets the folder be resolved the same way
  /// the rest of the app resolves it.
  static Future<String?> write(BootFailure failure, {String? dataDir}) async {
    try {
      final dir = dataDir ??
          (await AppPaths.resolve().timeout(const Duration(seconds: 2)))
              .dataDir;
      final file = File(p.join(dir, fileName));
      await file.parent.create(recursive: true);
      await file.writeAsString(_report(failure), flush: true);
      return file.path;
    } on Object {
      return null;
    }
  }

  static String _report(BootFailure failure) {
    final buffer = StringBuffer()
      ..writeln('Todo Tasks: the app could not finish starting')
      ..writeln('when: ${DateTime.now().toIso8601String()}')
      ..writeln('step: ${failure.step.name}')
      ..writeln('kind: ${failure.kind.name}')
      ..writeln('message: ${failure.message}')
      ..writeln('error: ${failure.cause ?? 'none'}')
      ..writeln()
      ..writeln(failure.stack?.toString() ?? 'no stack trace');
    return buffer.toString();
  }
}
