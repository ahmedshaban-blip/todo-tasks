import 'package:todo_tasks/features/auth/domain/entities/sign_in_failure.dart';

/// What the sign-in screen needs from the account service.
///
/// The auth feature owns its own contract, so its screens never import the sync
/// feature's data or presentation layers. The adapter in the composition root
/// is what implements it over the sync controller.
///
/// Implementations throw [SignInFailure]s, not infrastructure exceptions: the
/// screen above only ever has to know the auth feature's own vocabulary.
abstract class AuthGateway {
  Future<void> register({required String email, required String password});

  Future<void> signIn({required String email, required String password});

  /// Why the platform's secret store could not be read, or null when it was.
  String? get storageError;
}
