import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/domain/quick_add_parser.dart';
import 'package:todo_tasks/features/tasks/domain/repositories/tasks_repository.dart';

/// Turns one typed line into a task.
///
/// The parser has already read the date, the priority and the tags out of the
/// text; this decides the rest: an empty line adds nothing, and a line with no
/// date lands on the day the screen is showing. That rule lived in the shell
/// before, which meant a widget owned a scheduling policy.
class QuickAddTask {
  const QuickAddTask(this._repository);

  final TasksRepository _repository;

  /// The new task, or null when there was nothing to add.
  Future<Task?> call(
    QuickAddResult result, {
    DateTime? defaultScheduledDay,
  }) {
    if (result.isEmpty) return Future<Task?>.value();
    return _repository.add(
      title: result.title,
      scheduledDate: result.scheduledDate ?? defaultScheduledDay,
      dueDate: result.dueDate,
      priority: result.priority,
      tags: result.tags,
    );
  }
}
