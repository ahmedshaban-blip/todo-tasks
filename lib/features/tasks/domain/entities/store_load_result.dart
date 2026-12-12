import 'package:todo_tasks/features/tasks/domain/entities/task.dart';

class StoreLoadResult {
  const StoreLoadResult({required this.tasks, this.recoveredFrom});

  final List<Task> tasks;

  /// Set when the main file could not be read and the data came from a backup
  /// or the previous version. The app tells the user when this happens.
  final String? recoveredFrom;
}
