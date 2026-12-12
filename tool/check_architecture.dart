// Checks the dependency rules the architecture brief lays down, and fails the
// build when one of them is broken.
//
//   dart run tool/check_architecture.dart
//
// The rules:
//   * domain imports nothing from Flutter, from data or from presentation;
//   * core imports no feature;
//   * theme and shared import no feature;
//   * a feature imports another feature only through its domain layer.
import 'dart:io';

const String _libPrefix = 'package:todo_tasks/';

/// Feature names, discovered from the folders under lib/features.
Set<String> _features() {
  final dir = Directory('lib/features');
  if (!dir.existsSync()) return <String>{};
  return dir
      .listSync()
      .whereType<Directory>()
      .map((entry) => entry.path.split('/').last)
      .toSet();
}

Iterable<File> _dartFiles(String path) {
  final dir = Directory(path);
  if (!dir.existsSync()) return <File>[];
  return dir
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'))
      .where((file) => !file.path.contains('app_localizations'));
}

List<String> _importsOf(File file) {
  return file
      .readAsLinesSync()
      .where((line) => line.startsWith('import ') || line.startsWith('export '))
      .map((line) => line.split("'").elementAt(1))
      .where((uri) => uri.startsWith(_libPrefix))
      .map((uri) => uri.substring(_libPrefix.length))
      .toList();
}

void main() {
  final problems = <String>[];
  final features = _features();

  for (final feature in features) {
    for (final file in _dartFiles('lib/features/$feature/domain')) {
      for (final import in _importsOf(file)) {
        if (import.startsWith('package:')) {
          problems.add('${file.path}: domain imports a package ($import)');
        } else if (import.contains('/data/') ||
            import.contains('/presentation/')) {
          problems.add('${file.path}: domain imports $import');
        }
      }
    }
    for (final file in _dartFiles('lib/features/$feature')) {
      if (!file.path.contains('/data/') &&
          !file.path.contains('/presentation/')) {
        continue;
      }
      for (final import in _importsOf(file)) {
        for (final other in features) {
          if (other == feature) continue;
          if (import.endsWith('_public.dart')) continue;
          if (import.contains('features/$other/data/') ||
              import.contains('features/$other/presentation/')) {
            problems.add(
              '${file.path}: reaches into another feature ($import)',
            );
          }
        }
      }
    }
  }

  for (final file in _dartFiles('lib/core')) {
    for (final import in _importsOf(file)) {
      if (import.contains('features/')) {
        problems.add('${file.path}: core imports a feature ($import)');
      }
    }
  }

  for (final path in <String>['lib/theme', 'lib/shared']) {
    for (final file in _dartFiles(path)) {
      for (final import in _importsOf(file)) {
        if (import.contains('features/')) {
          problems.add('${file.path}: $path imports a feature ($import)');
        }
      }
    }
  }

  if (problems.isEmpty) {
    stdout.writeln('Architecture rules hold.');
    return;
  }
  for (final problem in problems) {
    stderr.writeln('  $problem');
  }
  stderr.writeln('${problems.length} architecture problem(s).');
  exitCode = 1;
}
