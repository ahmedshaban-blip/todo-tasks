import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:todo_tasks/app/di/dependency_injection.dart';
import 'package:todo_tasks/features/tasks/presentation/cubit/tasks_cubit.dart';

import 'package:material_ui/material_ui.dart';
import 'package:todo_tasks/app.dart';
import 'package:todo_tasks/core/services/clock.dart';
import 'package:todo_tasks/features/settings/data/settings_store.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/data/repositories/task_repository.dart';
import 'package:todo_tasks/features/tasks/data/datasources/task_store.dart';
import 'package:todo_tasks/features/settings/domain/app_settings.dart';
import 'package:todo_tasks/core/services/file_dialogs.dart';

/// Records what the app would have asked the operating system to do.
class FakeFileDialogs implements FileDialogs {
  FakeFileDialogs({this.savePath, this.openPath});

  String? savePath;
  String? openPath;
  int saveCalls = 0;
  int openCalls = 0;

  @override
  Future<String?> pickSavePath({required String suggestedName}) async {
    saveCalls++;
    return savePath;
  }

  @override
  Future<String?> pickOpenPath() async {
    openCalls++;
    return openPath;
  }
}

/// One throwaway app instance: its own data folder, a pinned clock, and a
/// repository that has already loaded whatever tasks the test seeded.
class TestHarness {
  TestHarness({
    required this.dir,
    required this.clock,
    required this.store,
    required this.repo,
    required this.settings,
    required this.files,
  });

  final Directory dir;
  final FixedClock clock;
  final TaskStore store;
  final TaskRepository repo;
  final AppSettings settings;
  final FakeFileDialogs files;

  Widget get app => TodoTasksApp(
    dependencies: AppDependencies(
      repository: repo,
      settings: settings,
      files: files,
      clock: clock,
      createTasksCubit: () => TasksCubit(repo),
    ),
  );

  Future<void> dispose() async {
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
  }
}

DateTime defaultNow() => DateTime(2026, 12, 8, 9, 30);

Future<TestHarness> createHarness({
  DateTime? now,
  List<Task> tasks = const <Task>[],
  AppLanguage language = AppLanguage.system,
  AppThemeMode themeMode = AppThemeMode.light,
}) async {
  final dir = await Directory.systemTemp.createTemp('todo_tasks_test');
  final clock = FixedClock(now ?? defaultNow());
  final store = TaskStore(dataDir: dir, clock: clock);
  if (tasks.isNotEmpty) {
    await store.save(tasks);
  }
  final repo = TaskRepository(store: store, clock: clock, random: Random(7));
  await repo.load();
  final settings = AppSettings(
    store: SettingsStore(dataDir: dir.path),
    language: language,
    themeMode: themeMode,
  );
  return TestHarness(
    dir: dir,
    clock: clock,
    store: store,
    repo: repo,
    settings: settings,
    files: FakeFileDialogs(),
  );
}

/// A task with sensible defaults, so tests only state what they care about.
Task makeTask({
  String id = 't1',
  String title = 'Task',
  String notes = '',
  DateTime? scheduled,
  DateTime? due,
  TaskStatus status = TaskStatus.notStarted,
  TaskPriority priority = TaskPriority.none,
  List<String> tags = const <String>[],
  List<ChecklistItem> checklist = const <ChecklistItem>[],
  DateTime? completedAt,
  DateTime? archivedAt,
  int sortIndex = 0,
  DateTime? reminderAt,
  int? reminderOffsetMinutes,
  Recurrence recurrence = Recurrence.none,
  String? seriesId,
  DateTime? recurrenceAnchor,
}) {
  final created = DateTime(2026, 12, 1, 8);
  return Task(
    id: id,
    title: title,
    notes: notes,
    scheduledDate: scheduled,
    dueDate: due,
    status: status,
    priority: priority,
    tags: tags,
    checklist: checklist,
    createdAt: created,
    updatedAt: created,
    completedAt: completedAt,
    archivedAt: archivedAt,
    sortIndex: sortIndex,
    reminderAt: reminderAt,
    reminderOffsetMinutes: reminderOffsetMinutes,
    recurrence: recurrence,
    seriesId: seriesId,
    recurrenceAnchor: recurrenceAnchor,
  );
}

/// WCAG 2.1 contrast ratio, so colour decisions are measured, not eyeballed.
double contrastRatio(Color a, Color b) {
  double channel(double value) => value <= 0.03928
      ? value / 12.92
      : pow((value + 0.055) / 1.055, 2.4).toDouble();
  double luminance(Color color) =>
      0.2126 * channel(color.r) +
      0.7152 * channel(color.g) +
      0.0722 * channel(color.b);
  final first = luminance(a);
  final second = luminance(b);
  final lighter = first > second ? first : second;
  final darker = first > second ? second : first;
  return (lighter + 0.05) / (darker + 0.05);
}
