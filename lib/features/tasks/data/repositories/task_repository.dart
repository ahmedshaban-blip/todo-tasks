import 'dart:async';
import 'dart:math';

import 'package:todo_tasks/core/services/clock.dart';
import 'package:todo_tasks/core/utils/date_x.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/data/models/task_codec.dart';
import 'package:todo_tasks/features/tasks/domain/repositories/tasks_repository.dart';
import 'package:todo_tasks/features/tasks/domain/recurring_task.dart';
import 'package:todo_tasks/features/tasks/domain/task_queries.dart';
import 'package:todo_tasks/features/tasks/data/datasources/task_store.dart';

part 'task_repository_mutations.dart';
part 'task_repository_checklist.dart';
part 'task_repository_bulk.dart';
part 'task_repository_io.dart';
part 'task_repository_commit.dart';

class _UndoEntry {
  const _UndoEntry(this.tasks, {this.generatedId, this.generatedUpdatedAt});

  final List<Task> tasks;

  /// The occurrence a completion created, when it created one. Undo uses it to
  /// tell a copy nobody touched from one that has been edited since.
  final String? generatedId;
  final DateTime? generatedUpdatedAt;
}

/// The single source of truth for tasks. Every change goes through one commit
/// path, which keeps an undo snapshot, notifies the UI, and writes to disk.
class TaskRepository implements TasksRepository {
  TaskRepository({
    required TaskStore store,
    required Clock clock,
    Random? random,
    int maxUndo = 50,
  }) : _store = store,
       _clock = clock,
       _random = random ?? Random(),
       _maxUndo = maxUndo;

  /// One broadcast stream: every listener hears every change, and a listener
  /// that arrives late is told the current list by reading [tasks].
  final StreamController<void> _changes = StreamController<void>.broadcast();

  @override
  Stream<void> get changes => _changes.stream;

  final TaskStore _store;
  final Clock _clock;
  final Random _random;
  final int _maxUndo;

  final List<_UndoEntry> _undo = <_UndoEntry>[];
  List<Task> _tasks = <Task>[];
  int _nextSortIndex = 1;

  /// The last queued write, so saves take turns instead of racing for the same
  /// temporary file. See [_actPersist].
  Future<void> _writes = Future<void>.value();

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
    _changes.add(null);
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
    DateTime? reminderAt,
    int? reminderOffsetMinutes,
    Recurrence recurrence = Recurrence.none,
  }) => _actAdd(
    this,
    title,
    notes,
    scheduledDate,
    dueDate,
    status,
    priority,
    tags,
    checklist,
    reminderAt,
    reminderOffsetMinutes,
    recurrence,
  );

  @override
  Future<void> update(Task task) => _actUpdate(this, task);

  @override
  Future<void> setStatus(String id, TaskStatus status) =>
      _actSetStatus(this, id, status);

  @override
  Future<void> toggleDone(String id) => _actToggleDone(this, id);

  @override
  Future<void> setChecklistItem(String taskId, String itemId, bool done) =>
      _actSetChecklistItem(this, taskId, itemId, done);

  @override
  Future<void> addChecklistItem(String taskId, String text) =>
      _actAddChecklistItem(this, taskId, text);

  @override
  Future<void> removeChecklistItem(String taskId, String itemId) =>
      _actRemoveChecklistItem(this, taskId, itemId);

  @override
  Future<void> archive(String id) => _actArchive(this, id);

  @override
  Future<void> unarchive(String id) => _actUnarchive(this, id);

  @override
  Future<void> delete(String id) => _actDelete(this, id);

  /// Moves a task to a day. Both dates move, so a task dragged out of Overdue
  /// stops being overdue.
  @override
  Future<void> moveToDay(String id, DateTime day) =>
      _actMoveToDay(this, id, day);

  /// Clears the whole Overdue view in one action: every late task is scheduled
  /// for today and its due date moves to today.
  @override
  Future<int> moveAllOverdueToToday() => _actMoveAllOverdueToToday(this);

  /// Archives finished tasks. With [olderThanDays] above zero, only tasks that
  /// were finished at least that many days ago.
  @override
  Future<int> archiveCompleted({int olderThanDays = 0}) =>
      _actArchiveCompleted(this, olderThanDays);

  /// Called at startup: applies the auto-archive rule from settings.
  @override
  Future<int> runAutoArchive({required bool enabled, required int days}) =>
      _actRunAutoArchive(this, enabled, days);

  @override
  Future<void> undo() => _actUndo(this);

  @override
  String exportJson() => TaskCodec.encode(_tasks, savedAt: _clock.now());

  /// Imports tasks. With [replace] the imported list becomes the whole list;
  /// otherwise tasks whose id is already present are skipped.
  @override
  Future<int> importTasks(List<Task> incoming, {required bool replace}) =>
      _actImportTasks(this, incoming, replace);

  @override
  Future<int> importJson(String source, {required bool replace}) =>
      _actImportJson(this, source, replace);

  @override
  Future<void> backupNow() => _actBackupNow(this);

  @override
  Future<void> restoreBackup(String path) => _actRestoreBackup(this, path);

  Future<void> _replace(Task task) => _actReplace(this, task);

  Future<void> _commit(List<Task> next, {Task? generated}) async {
    _undo.add(
      _UndoEntry(
        _tasks,
        generatedId: generated?.id,
        generatedUpdatedAt: generated?.updatedAt,
      ),
    );
    if (_undo.length > _maxUndo) _undo.removeAt(0);
    _tasks = next;
    _changes.add(null);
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
  Future<void> clearLocalCopy() => _actClearLocalCopy(this);

  @override
  Future<void> replaceFromSync(List<Task> tasks) =>
      _actReplaceFromSync(this, tasks);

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

  void _notify() => _changes.add(null);

  Future<void> _persist() => _actPersist(this);

  void _reindexSortOrder() => _actReindexSortOrder(this);

  List<String> _cleanTags(List<String> tags) => _actCleanTags(this, tags);

  String _newId() => _actNewId(this);
}
