import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:todo_tasks/core/services/clock.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/data/models/task_codec.dart';
import 'package:todo_tasks/features/tasks/data/datasources/task_store.dart';

import '../helpers.dart';

void main() {
  late Directory dir;
  late FixedClock clock;
  late TaskStore store;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('todo_tasks_store');
    clock = FixedClock(defaultNow());
    store = TaskStore(dataDir: dir, clock: clock, keepBackups: 3);
  });

  tearDown(() async {
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  group('loading and saving', () {
    test('an empty folder loads as no tasks', () async {
      final result = await store.load();
      expect(result.tasks, isEmpty);
      expect(result.recoveredFrom, isNull);
    });

    test('what is saved comes back', () async {
      final tasks = <Task>[
        makeTask(id: 'a', title: 'أول مهمة'),
        makeTask(id: 'b', title: 'second'),
      ];
      await store.save(tasks);

      final reloaded = await TaskStore(dataDir: dir, clock: clock).load();
      expect(reloaded.tasks.length, 2);
      expect(reloaded.tasks.first.title, 'أول مهمة');
      expect(reloaded.tasks.last.title, 'second');
      expect(reloaded.recoveredFrom, isNull);
    });

    test('the previous version is kept as a .bak file', () async {
      await store.save(<Task>[makeTask(id: 'a')]);
      await store.save(<Task>[makeTask(id: 'a'), makeTask(id: 'b')]);

      expect(await store.backupOfPrevious.exists(), isTrue);
      final previous = await store.backupOfPrevious.readAsString();
      expect(TaskCodec.decode(previous).length, 1);
    });

    test('a damaged main file falls back to the previous version', () async {
      await store.save(<Task>[makeTask(id: 'a')]);
      await store.save(<Task>[makeTask(id: 'a'), makeTask(id: 'b')]);
      await store.file.writeAsString('{ this is not json');

      final result = await store.load();
      expect(result.tasks.length, 1);
    });

    test('a damaged file and backup fall back to the newest backup', () async {
      await store.save(<Task>[makeTask(id: 'a')]);
      final backup = await store.backupNow(<Task>[makeTask(id: 'a')]);
      expect(backup, isNotNull);

      await store.file.writeAsString('broken');
      await store.backupOfPrevious.writeAsString('also broken');

      final result = await store.load();
      expect(result.tasks.length, 1);
      expect(result.recoveredFrom, isNotNull);
    });
  });

  group('backups', () {
    test('a backup is written, listed and can be read back', () async {
      final tasks = <Task>[makeTask(id: 'a'), makeTask(id: 'b')];
      final backup = await store.backupNow(tasks);
      expect(backup, isNotNull);

      final listed = await store.listBackups();
      expect(listed.length, 1);
      expect(listed.single.taskCount, 2);

      final restored = await store.readBackup(listed.single.path);
      expect(restored.length, 2);
    });

    test('no backup is written for an empty list', () async {
      expect(await store.backupNow(<Task>[]), isNull);
      expect(await store.listBackups(), isEmpty);
    });

    test('old backups are pruned to the limit', () async {
      for (var i = 0; i < 5; i++) {
        clock.advance(const Duration(minutes: 1));
        await store.backupNow(<Task>[makeTask(id: 't$i')]);
      }
      final listed = await store.listBackups();
      expect(listed.length, 3);
    });

    test('a daily backup is written once a day', () async {
      final tasks = <Task>[makeTask(id: 'a')];
      expect(await store.ensureDailyBackup(tasks), isNotNull);
      expect(await store.ensureDailyBackup(tasks), isNull);
    });
  });

  group('export and import', () {
    test('export then import round trips', () async {
      final tasks = <Task>[makeTask(id: 'a', title: 'تصدير')];
      final path = '${dir.path}${Platform.pathSeparator}export.json';
      final file = await store.exportTo(path, tasks);
      expect(await file.exists(), isTrue);

      final imported = await store.importFrom(path);
      expect(imported.single.title, 'تصدير');
    });

    test('the default export lands in the exports folder', () async {
      final file = await store.exportToDefaultLocation(
        <Task>[makeTask(id: 'a')],
      );
      expect(file.path, contains('exports'));
      expect(await file.exists(), isTrue);
    });

    test('importing a missing file fails loudly', () async {
      expect(
        () => store.importFrom('${dir.path}/nope.json'),
        throwsA(isA<FileSystemException>()),
      );
    });
  });

  group('codec', () {
    test('rejects text that is not JSON', () {
      expect(() => TaskCodec.decode('hello'), throwsFormatException);
      expect(() => TaskCodec.decode(''), throwsFormatException);
    });

    test('rejects a file from a newer version', () {
      expect(
        () => TaskCodec.decode('{"schemaVersion": 99, "tasks": []}'),
        throwsFormatException,
      );
    });

    test('accepts a bare list, so a hand-made file still imports', () {
      final tasks = TaskCodec.decode('[{"id": "x", "title": "hand made"}]');
      expect(tasks.single.title, 'hand made');
    });

    test('rejects a document with no task list', () {
      expect(
        () => TaskCodec.decode('{"schemaVersion": 1}'),
        throwsFormatException,
      );
    });
  });
}
