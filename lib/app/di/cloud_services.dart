import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/features/sync/domain/cloud_session.dart';
import 'package:todo_tasks/features/sync/presentation/session_listenable.dart';
import 'package:todo_tasks/features/sync/presentation/sync_controller.dart';

/// The cloud half of the app, handed to the widget tree in one object.
///
/// Null means the app is running with no cloud at all, which is what the
/// existing widget tests do and what a build without a Worker address does:
/// every task feature keeps working, and nothing offers to sync.
class CloudServices {
  CloudServices({required this.session, required this.sync})
      : listenable = Listenable.merge(<Listenable>[
          SessionListenable(session),
          sync,
        ]);

  final CloudSession session;
  final SyncController sync;

  /// Rebuilds when the account or the sync status changes.
  final Listenable listenable;
}
