import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/features/sync/domain/cloud_session.dart';

/// The session as something a widget can listen to.
///
/// The session itself is pure Dart, because it is a domain object. Flutter's
/// `ListenableBuilder` wants a [Listenable], so this adapter forwards the
/// session's notifications and nothing else.
class SessionListenable extends ChangeNotifier {
  SessionListenable(this.session) {
    session.addListener(notifyListeners);
  }

  final CloudSession session;

  @override
  void dispose() {
    session.removeListener(notifyListeners);
    super.dispose();
  }
}
