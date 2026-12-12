import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'package:todo_tasks/core/storage/atomic_file.dart';
import 'package:todo_tasks/features/sync/domain/entities/sync_state.dart';

class SyncStateStore {
  SyncStateStore({required this.dataDir});

  final String dataDir;

  File get file => File(p.join(dataDir, 'sync_state.json'));

  Future<SyncState> load() async {
    try {
      final text = await AtomicFile(file).read();
      if (text == null || text.trim().isEmpty) return const SyncState();
      final data = jsonDecode(text);
      if (data is! Map) return const SyncState();
      return SyncState.fromJson(data.cast<String, Object?>());
    } on FormatException {
      return const SyncState();
    } on FileSystemException {
      return const SyncState();
    }
  }

  Future<void> save(SyncState state) async {
    await Directory(dataDir).create(recursive: true);
    await AtomicFile(file)
        .write(const JsonEncoder.withIndent('  ').convert(state.toJson()));
  }

  Future<void> clear() async {
    for (final target in <File>[file, AtomicFile(file).backupFile]) {
      try {
        if (await target.exists()) await target.delete();
      } on FileSystemException {
        // Nothing to do: the next save writes a fresh file anyway.
      }
    }
  }
}
