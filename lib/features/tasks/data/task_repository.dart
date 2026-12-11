import 'dart:math';

import 'package:flutter/foundation.dart';

import 'package:todo_tasks/core/clock.dart';
import 'package:todo_tasks/core/date_x.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/data/task_codec.dart';
import 'package:todo_tasks/features/tasks/domain/repositories/tasks_repository.dart';
import 'package:todo_tasks/features/tasks/domain/task_queries.dart';
import 'package:todo_tasks/features/tasks/data/task_store.dart';

class _UndoEntry {
  const _UndoEntry(this.tasks);

  final List<Task> tasks;
}

/// The single source of truth for tasks. Every change goes through one commit
/// path, which keeps an undo snapshot, notifies the UI, and writes to disk.
class TaskRepository extends ChangeNotifier implements TasksRepository {
  TaskRepository({
    required TaskStore store,
    required Clock clock,
    Random? random,
    int maxUndo = 50,
  })  : _store = store,
        _clock = clock,
        _random = random ?? Random(),
        _maxUndo = maxUndo;

  @override
  Listenable get changes => this;

  final TaskStore _store;
  final Clock _clock;
  final Random _random;
  final int _maxUndo;

  final List<_UndoEntry> _undo = <_UndoEntry>[];
  List<Task> _tasks = <Task>[];
  int _nextSortIndex = 1;

  /// Set when the last save failed, so the shell can tell the user instead of
  /// pretending the change was written.
  @override
  String? lastError;

  /// Set when the task file had to be recovered from a backup at startup.
  @override
  String? startupNotice;

  @override
  List<Task> get tasks => List<Task>.unmodifiable(_tasks);

  TaskStore get store => _store;

  @override
  DateTime get today => DateX.dateOnly(_clock.now());

  @override
  bool get canUndo => _undo.isNotEmpty;

  @override
  ViewCounts get counts => TaskQueries.counts(_tasks, today);

  @override
  Task? byId(String id) {
    for (final task in _tasks) {
      if (task.id == id) return task;
    }
    return null;
  }

  /// Loads the local file.
  ///
  /// [source] lets the caller hand in rows it has already read and vetted (the
  /// account cache does that), so the file is not read twice and a file that
  /// belongs to another account is never loaded at all.
  Future<void> load({StoreLoadResult? source}) async {
    final result = source ?? await _store.load();
    _tasks = result.tasks;
    startupNotice = result.recoveredFrom == null
        ? null
        : 'Recovered your tasks from a backup file after the main data file '
            'could not be read.';
    _reindexSortOrder();
    notifyListeners();
    // A backup a day, kept in the data folder, so a bad edit is never final.
    await _store.ensureDailyBackup(_tasks);
  }

  @override
  Future<Task> add({
    required String title,
    String notes = '',
    DateTime? scheduledDate,
    DateTime? dueDate,
    TaskStatus status = TaskStatus.notStarted,
    TaskPriority priority = TaskPriority.none,
    List<String> tags = const <String>[],
    List<ChecklistItem> checklist = const <ChecklistItem>[],
  }) async {
    final now = _clock.now();
    final task = Task(
      id: _newId(),
      title: title.trim(),
      notes: notes.trim(),
      scheduledDate: DateX.dateOnlyOrNull(scheduledDate),
      dueDate: DateX.dateOnlyOrNull(dueDate),
      status: status,
      priority: priority,
      tags: _cleanTags(tags),
      checklist: checklist,
      createdAt: now,
      updatedAt: now,
      completedAt: status.isFinished ? now : null,
      sortIndex: _nextSortIndex++,
    );
    await _commit(<Task>[..._tasks, task]);
    return task;
  }

  @override
  Future<void> update(Task task) async {
    final index = _tasks.indexWhere((entry) => entry.id == task.id);
    if (index == -1) return;
    final previous = _tasks[index];
    final now = _clock.now();
    DateTime? completedAt;
    if (task.status.isFinished) {
      completedAt = previous.status.isFinished
          ? (previous.completedAt ?? now)
          : now;
    }
    final next = <Task>[..._tasks];
    next[index] = task.copyWith(
      updatedAt: now,
      completedAt: completedAt,
      clearCompletedAt: !task.status.isFinished,
      tags: _cleanTags(task.tags),
    );
    await _commit(next);
  }

  @override
  Future<void> setStatus(String id, TaskStatus status) async {
    final task = byId(id);
    if (task == null) return;
    final now = _clock.now();
    await _replace(task.copyWith(
      status: status,
      updatedAt: now,
      completedAt: status.isFinished ? (task.completedAt ?? now) : null,
      clearCompletedAt: !status.isFinished,
    ));
  }

  @override
  Future<void> toggleDone(String id) async {
    final task = byId(id);
    if (task == null) return;
    await setStatus(
      id,
      task.status.isFinished ? TaskStatus.notStarted : TaskStatus.done,
    );
  }

  @override
  Future<void> setChecklistItem(String taskId, String itemId, bool done) async {
    final task = byId(taskId);
    if (task == null) return;
    final items = <ChecklistItem>[
      for (final item in task.checklist)
        item.id == itemId ? item.copyWith(done: done) : item,
    ];
    await _replace(task.copyWith(checklist: items, updatedAt: _clock.now()));
  }

  @override
  Future<void> addChecklistItem(String taskId, String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    final task = byId(taskId);
    if (task == null) return;
    await _replace(task.copyWith(
      checklist: <ChecklistItem>[
        ...task.checklist,
        ChecklistItem(id: _newId(), text: trimmed),
      ],
      updatedAt: _clock.now(),
    ));
  }

  @override
  Future<void> removeChecklistItem(String taskId, String itemId) async {
    final task = byId(taskId);
    if (task == null) return;
    await _replace(task.copyWith(
      checklist: <ChecklistItem>[
        for (final item in task.checklist)
          if (item.id != itemId) item,
      ],
      updatedAt: _clock.now(),
    ));
  }

  @override
  Future<void> archive(String id) async {
    final task = byId(id);
    if (task == null) return;
    await _replace(task.copyWith(
      archivedAt: _clock.now(),
      updatedAt: _clock.now(),
    ));
  }

  @override
  Future<void> unarchive(String id) async {
    final task = byId(id);
    if (task == null) return;
    await _replace(task.copyWith(
      clearArchivedAt: true,
      updatedAt: _clock.now(),
    ));
  }

  @override
  Future<void> delete(String id) async {
    if (byId(id) == null) return;
    await _commit(<Task>[
      for (final task in _tasks)
        if (task.id != id) task,
    ]);
  }

  /// Moves a task to a day. Both dates move, so a task dragged out of Overdue
  /// stops being overdue.
  @override
  Future<void> moveToDay(String id, DateTime day) async {
    final task = byId(id);
    if (task == null) return;
    final target = DateX.dateOnly(day);
    final due = task.dueDate;
    await _replace(task.copyWith(
      scheduledDate: target,
      dueDate: due != null && due.isBefore(target) ? target : due,
      updatedAt: _clock.now(),
    ));
  }

  /// Clears the whole Overdue view in one action: every late task is scheduled
  /// for today and its due date moves to today.
  @override
  Future<int> moveAllOverdueToToday() async {
    final now = today;
    final late = TaskQueries.forView(TaskView.overdue, _tasks, now);
    if (late.isEmpty) return 0;
    final ids = <String>{for (final task in late) task.id};
    final stamp = _clock.now();
    await _commit(<Task>[
      for (final task in _tasks)
        if (ids.contains(task.id))
          task.copyWith(
            scheduledDate: now,
            dueDate: now,
            updatedAt: stamp,
          )
        else
          task,
    ]);
    return ids.length;
  }

  /// Archives finished tasks. With [olderThanDays] above zero, only tasks that
  /// were finished at least that many days ago.
  @override
  Future<int> archiveCompleted({int olderThanDays = 0}) async {
    final cutoff = DateX.addDays(today, -olderThanDays);
    final stamp = _clock.now();
    final targets = <String>{
      for (final task in _tasks)
        if (!task.isArchived &&
            task.isFinished &&
            (olderThanDays <= 0 ||
                !(task.completedAt ?? task.updatedAt).isAfter(cutoff)))
          task.id,
    };
    if (targets.isEmpty) return 0;
    await _commit(<Task>[
      for (final task in _tasks)
        if (targets.contains(task.id))
          task.copyWith(archivedAt: stamp, updatedAt: stamp)
        else
          task,
    ]);
    return targets.length;
  }

  /// Called at startup: applies the auto-archive rule from settings.
  @override
  Future<int> runAutoArchive({
    required bool enabled,
    required int days,
  }) async {
    if (!enabled || days <= 0) return 0;
    final archived = await archiveCompleted(olderThanDays: days);
    if (archived > 0) await _store.ensureDailyBackup(_tasks);
    return archived;
  }

  @override
  Future<void> undo() async {
    if (_undo.isEmpty) return;
    final entry = _undo.removeLast();
    _tasks = entry.tasks;
    _reindexSortOrder();
    notifyListeners();
    await _persist();
  }

  @override
  String exportJson() => TaskCodec.encode(_tasks, savedAt: _clock.now());

  /// Imports tasks. With [replace] the imported list becomes the whole list;
  /// otherwise tasks whose id is already present are skipped.
  @override
  Future<int> importTasks(List<Task> incoming, {required bool replace}) async {
    if (replace) {
      final next = incoming.toList();
      await _commit(next);
      _reindexSortOrder();
      return next.length;
    }
    final existing = <String>{for (final task in _tasks) task.id};
    final additions = <Task>[
      for (final task in incoming)
        if (!existing.contains(task.id)) task,
    ];
    if (additions.isEmpty) return 0;
    await _commit(<Task>[..._tasks, ...additions]);
    return additions.length;
  }

  @override
  Future<int> importJson(String source, {required bool replace}) async {
    final tasks = TaskCodec.decode(source);
    return importTasks(tasks, replace: replace);
  }

  @override
  Future<void> backupNow() async {
    await _store.backupNow(_tasks);
  }

  @override
  Future<void> restoreBackup(String path) async {
    final tasks = await _store.readBackup(path);
    await _commit(tasks);
    _reindexSortOrder();
  }

  Future<void> _replace(Task task) async {
    final index = _tasks.indexWhere((entry) => entry.id == task.id);
    if (index == -1) return;
    final next = <Task>[..._tasks];
    next[index] = task;
    await _commit(next);
  }

  Future<void> _commit(List<Task> next) async {
    _undo.add(_UndoEntry(_tasks));
    if (_undo.length > _maxUndo) _undo.removeAt(0);
    _tasks = next;
    notifyListeners();
    await _persist();
  }

  /// Replaces every task with what a sync produced.
  ///
  /// Not an undoable edit: a sync is not something the person did, and an undo
  /// of it would fight the next sync instead of undoing a change anyone
  /// recognises. It still notifies and still writes, so a pull that landed is
  /// on disk before the next thing happens.
  /// Empties the local copy and deletes it from disk. Signing out uses this,
  /// because the confirmation says this computer's tasks and backups are gone.
  @override
  Future<void> clearLocalCopy() async {
    _tasks = <Task>[];
    clearHistory();
    await _store.clearAll();
    notifyListeners();
  }

  @override
  Future<void> replaceFromSync(List<Task> tasks) async {
    if (_sameTasks(_tasks, tasks)) return;
    _tasks = tasks;
    _reindexSortOrder();
    notifyListeners();
    await _persist();
  }

  /// Forgets the undo history, for when the rows under it are gone.
  @override
  void clearHistory() => _undo.clear();

  static bool _sameTasks(List<Task> a, List<Task> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  Future<void> _persist() async {
    try {
      await _store.save(_tasks);
      if (lastError != null) {
        lastError = null;
        notifyListeners();
      }
    } on Object catch (error) {
      lastError = 'Could not save to disk: $error';
      notifyListeners();
    }
  }

  void _reindexSortOrder() {
    var highest = 0;
    for (final task in _tasks) {
      if (task.sortIndex > highest) highest = task.sortIndex;
    }
    _nextSortIndex = highest + 1;
  }

  List<String> _cleanTags(List<String> tags) {
    final seen = <String>{};
    final cleaned = <String>[];
    for (final tag in tags) {
      final trimmed = tag.trim().replaceAll('#', '');
      if (trimmed.isEmpty) continue;
      if (seen.add(trimmed.toLowerCase())) cleaned.add(trimmed);
    }
    return cleaned;
  }

  String _newId() {
    final stamp = _clock.now().microsecondsSinceEpoch.toRadixString(36);
    final noise = _random.nextInt(1 << 32).toRadixString(36).padLeft(7, '0');
    return 't$stamp$noise';
  }
}
