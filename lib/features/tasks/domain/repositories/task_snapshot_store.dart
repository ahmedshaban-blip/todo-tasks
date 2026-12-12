import 'package:todo_tasks/features/tasks/domain/entities/store_load_result.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';

/// The whole task file, read and written as one snapshot.
///
/// The repository works through this, and so does anything that has to keep a
/// second copy of the rows (the account cache, a backup). It is a contract in
/// the domain so no feature has to import the file-backed store.
abstract class TaskSnapshotStore {
  Future<StoreLoadResult> load();

  Future<void> save(List<Task> tasks);

  Future<void> clearAll();

  /// Removes every copy of the rows: the file, its previous version, the dated
  /// backups and the folder they live in. Used when the rows belong to an
  /// account that is being signed out.
  Future<void> deleteEverything();
}
