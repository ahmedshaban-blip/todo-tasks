import 'package:todo_tasks/features/sync/domain/entities/models.dart';

/// Where the signed-in tokens live.
///
/// The tokens never touch the JSON data file: that file is copied, exported,
/// backed up and read by anyone with the folder, and a refresh token in it is
/// an account anyone can take. The real store is the operating system's own
/// secret store; [MemoryTokenStore] exists so tests can run the same code
/// without one.
abstract class TokenStore {
  Future<StoredSession?> read();

  Future<void> write(StoredSession session);

  Future<void> clear();
}
