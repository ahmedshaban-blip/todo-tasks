part of 'task_repository.dart';

/// The checklist's own edits: one line at a time, through the same commit path.

Future<void> _actSetChecklistItem(
  TaskRepository a,
  String taskId,
  String itemId,
  bool done,
) async {
  final task = a.byId(taskId);
  if (task == null) return;
  final items = <ChecklistItem>[
    for (final item in task.checklist)
      item.id == itemId ? item.copyWith(done: done) : item,
  ];
  await a._replace(task.copyWith(checklist: items, updatedAt: a._clock.now()));
}

Future<void> _actAddChecklistItem(
  TaskRepository a,
  String taskId,
  String text,
) async {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return;
  final task = a.byId(taskId);
  if (task == null) return;
  await a._replace(
    task.copyWith(
      checklist: <ChecklistItem>[
        ...task.checklist,
        ChecklistItem(id: a._newId(), text: trimmed),
      ],
      updatedAt: a._clock.now(),
    ),
  );
}

Future<void> _actRemoveChecklistItem(
  TaskRepository a,
  String taskId,
  String itemId,
) async {
  final task = a.byId(taskId);
  if (task == null) return;
  await a._replace(
    task.copyWith(
      checklist: <ChecklistItem>[
        for (final item in task.checklist)
          if (item.id != itemId) item,
      ],
      updatedAt: a._clock.now(),
    ),
  );
}
