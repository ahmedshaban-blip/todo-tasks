import 'package:todo_tasks/features/sync/domain/cloud_session.dart';
import 'package:todo_tasks/features/sync/presentation/sync_controller.dart';

/// The cloud half of the app, handed to the widget tree in one object.
///
/// Null means the app is running with no cloud at all, which is what the
/// existing widget tests do and what a build without a Worker address does:
/// every task feature keeps working, and nothing offers to sync.
class CloudServices {
  const CloudServices({required this.session, required this.sync});

  final CloudSession session;
  final SyncController sync;
}
