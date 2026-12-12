import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'package:todo_tasks/core/storage/atomic_file.dart';

import 'package:todo_tasks/features/settings/domain/repositories/settings_repository.dart';

/// Small JSON file next to the task data: interface language, theme, and the
/// auto-archive rule.
class SettingsStore implements SettingsRepository {
  SettingsStore({required this.dataDir});

  final String dataDir;

  File get file => File(p.join(dataDir, 'settings.json'));

  @override
  Future<Map<String, Object?>> load() async {
    try {
      final text = await AtomicFile(file).read();
      if (text == null || text.trim().isEmpty) return <String, Object?>{};
      final data = jsonDecode(text);
      if (data is Map) return data.cast<String, Object?>();
      return <String, Object?>{};
    } on FormatException {
      return <String, Object?>{};
    } on FileSystemException {
      return <String, Object?>{};
    }
  }

  @override
  Future<void> save(Map<String, Object?> values) async {
    await AtomicFile(file)
        .write(const JsonEncoder.withIndent('  ').convert(values));
  }
}
