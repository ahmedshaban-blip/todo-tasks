import 'package:todo_tasks/features/auth/domain/entities/sign_in_failure.dart';
import 'package:todo_tasks/features/auth/domain/repositories/auth_gateway.dart';
import 'package:todo_tasks/features/sync/domain/entities/cloud_error.dart';
import 'package:todo_tasks/features/sync/domain/cloud_session.dart';
import 'package:todo_tasks/features/sync/presentation/sync_controller.dart';

/// The sync controller, seen through the auth feature's contract.
///
/// This is where the two features meet: sync knows nothing about auth, auth
/// knows nothing about sync's errors, and the translation lives here, in the
/// composition root.
class SyncAuthGateway implements AuthGateway {
  const SyncAuthGateway({required this.session, required this.sync});

  final CloudSession session;
  final SyncController sync;

  @override
  Future<void> register({required String email, required String password}) =>
      _guard(() => sync.register(email: email, password: password));

  @override
  Future<void> signIn({required String email, required String password}) =>
      _guard(() => sync.signIn(email: email, password: password));

  @override
  String? get storageError => session.storageError;

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on CloudException catch (error) {
      throw SignInFailure(
        kind: switch (error.kind) {
          CloudErrorKind.offline => SignInFailureKind.offline,
          CloudErrorKind.unauthorized => SignInFailureKind.unauthorized,
          CloudErrorKind.conflict => SignInFailureKind.conflict,
          CloudErrorKind.badRequest => SignInFailureKind.badRequest,
          CloudErrorKind.notFound => SignInFailureKind.notFound,
          CloudErrorKind.server => SignInFailureKind.server,
          CloudErrorKind.misconfigured => SignInFailureKind.misconfigured,
          CloudErrorKind.unknown => SignInFailureKind.unknown,
        },
        code: error.code,
        message: error.message,
        status: error.status,
      );
    }
  }
}
