import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/features/tasks/domain/task_queries.dart';

/// The things a key press can ask the shell to do.
class NewTaskIntent extends Intent {
  const NewTaskIntent();
}

class OpenPaletteIntent extends Intent {
  const OpenPaletteIntent();
}

class FocusSearchIntent extends Intent {
  const FocusSearchIntent();
}

class UndoIntent extends Intent {
  const UndoIntent();
}

class SwitchViewIntent extends Intent {
  const SwitchViewIntent(this.view);

  final TaskView view;
}

class ToggleDoneIntent extends Intent {
  const ToggleDoneIntent();
}

class EditSelectedIntent extends Intent {
  const EditSelectedIntent();
}

class DeleteSelectedIntent extends Intent {
  const DeleteSelectedIntent();
}

class MoveSelectionIntent extends Intent {
  const MoveSelectionIntent(this.delta);

  final int delta;
}

class CloseIntent extends Intent {
  const CloseIntent();
}

class OpenSettingsIntent extends Intent {
  const OpenSettingsIntent();
}

class ShowShortcutsIntent extends Intent {
  const ShowShortcutsIntent();
}
