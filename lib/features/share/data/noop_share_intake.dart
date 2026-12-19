import 'package:todo_tasks/features/share/domain/repositories/share_intake.dart';

/// The intake for a platform where nothing can share into the app.
class NoopShareIntake implements ShareIntake {
  const NoopShareIntake();

  @override
  Future<ShareRequest?> takeInitial() async => null;

  @override
  Stream<ShareRequest> get requests => const Stream<ShareRequest>.empty();
}
