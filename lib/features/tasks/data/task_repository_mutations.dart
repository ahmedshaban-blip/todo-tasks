part of 'task_repository.dart';

/// The changes a task can undergo, all through the repository commit path.

Future<Task> _actAdd(TaskRepository a, String title, String notes, DateTime? scheduledDate, DateTime? dueDate, TaskStatus status, TaskPriority priority, List<String> tags, List<ChecklistItem> checklist) async {
    final now = a._clock.now();
    final task = Task(
      id: a._newId(),
      title: title.trim(),
      notes: notes.trim(),
      scheduledDate: DateX.dateOnlyOrNull(scheduledDate),
      dueDate: DateX.dateOnlyOrNull(dueDate),
      status: status,
      priority: priority,
      tags: a._cleanTags(tags),
      checklist: checklist,
      createdAt: now,
      updatedAt: now,
      completedAt: status.isFinished ? now : null,
      sortIndex: a._nextSortIndex++,
    );
    await a._commit(<Task>[...a._tasks, task]);
    return task;
  }

Future<void> _actUpdate(TaskRepository a, Task task) async {
    final index = a._tasks.indexWhere((entry) => entry.id == task.id);
    if (index == -1) return;
    final previous = a._tasks[index];
    final now = a._clock.now();
    DateTime? completedAt;
    if (task.status.isFinished) {
      completedAt = previous.status.isFinished
          ? (previous.completedAt ?? now)
          : now;
    }
    final next = <Task>[...a._tasks];
    next[index] = task.copyWith(
      updatedAt: now,
      completedAt: completedAt,
      clearCompletedAt: !task.status.isFinished,
      tags: a._cleanTags(task.tags),
    );
    await a._commit(next);
  }

Future<void> _actSetStatus(TaskRepository a, String id, TaskStatus status) async {
    final task = a.byId(id);
    if (task == null) return;
    final now = a._clock.now();
    await a._replace(task.copyWith(
      status: status,
      updatedAt: now,
      completedAt: status.isFinished ? (task.completedAt ?? now) : null,
      clearCompletedAt: !status.isFinished,
    ));
  }

Future<void> _actToggleDone(TaskRepository a, String id) async {
    final task = a.byId(id);
    if (task == null) return;
    await a.setStatus(
      id,
      task.status.isFinished ? TaskStatus.notStarted : TaskStatus.done,
    );
  }

Future<void> _actArchive(TaskRepository a, String id) async {
    final task = a.byId(id);
    if (task == null) return;
    await a._replace(task.copyWith(
      archivedAt: a._clock.now(),
      updatedAt: a._clock.now(),
    ));
  }

Future<void> _actUnarchive(TaskRepository a, String id) async {
    final task = a.byId(id);
    if (task == null) return;
    await a._replace(task.copyWith(
      clearArchivedAt: true,
      updatedAt: a._clock.now(),
    ));
  }

Future<void> _actDelete(TaskRepository a, String id) async {
    if (a.byId(id) == null) return;
    await a._commit(<Task>[
      for (final task in a._tasks)
        if (task.id != id) task,
    ]);
  }

Future<void> _actMoveToDay(TaskRepository a, String id, DateTime day) async {
    final task = a.byId(id);
    if (task == null) return;
    final target = DateX.dateOnly(day);
    final due = task.dueDate;
    await a._replace(task.copyWith(
      scheduledDate: target,
      dueDate: due != null && due.isBefore(target) ? target : due,
      updatedAt: a._clock.now(),
    ));
  }

Future<void> _actSetChecklistItem(TaskRepository a, String taskId, String itemId, bool done) async {
    final task = a.byId(taskId);
    if (task == null) return;
    final items = <ChecklistItem>[
      for (final item in task.checklist)
        item.id == itemId ? item.copyWith(done: done) : item,
    ];
    await a._replace(task.copyWith(checklist: items, updatedAt: a._clock.now()));
  }

Future<void> _actAddChecklistItem(TaskRepository a, String taskId, String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    final task = a.byId(taskId);
    if (task == null) return;
    await a._replace(task.copyWith(
      checklist: <ChecklistItem>[
        ...task.checklist,
        ChecklistItem(id: a._newId(), text: trimmed),
      ],
      updatedAt: a._clock.now(),
    ));
  }

Future<void> _actRemoveChecklistItem(TaskRepository a, String taskId, String itemId) async {
    final task = a.byId(taskId);
    if (task == null) return;
    await a._replace(task.copyWith(
      checklist: <ChecklistItem>[
        for (final item in task.checklist)
          if (item.id != itemId) item,
      ],
      updatedAt: a._clock.now(),
    ));
  }
