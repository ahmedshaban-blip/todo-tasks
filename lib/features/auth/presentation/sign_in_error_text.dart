import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/features/auth/domain/entities/sign_in_failure.dart';

/// What the screen says when the account service refuses.
///
/// The server's code decides the sentence, and the kind is the fallback, so a
/// new code still lands on something sensible instead of a blank line.
String signInErrorText(AppLocalizations l10n, SignInFailure failure) {
  return switch (failure.code) {
    'invalid_credentials' => l10n.authWrongCredentials,
    'email_taken' => l10n.authEmailTaken,
    'weak_password' => l10n.authWeakPassword,
    'invalid_email' => l10n.authInvalidEmail,
    'session_ended' ||
    'invalid_refresh_token' ||
    'token_expired' ||
    'invalid_token' ||
    'missing_token' ||
    'signed_out' =>
      l10n.authSessionEnded,
    'server_misconfigured' => l10n.authServerMisconfigured,
    'not_configured' => l10n.authNotConfigured,
    _ => switch (failure.kind) {
        SignInFailureKind.offline => l10n.authOffline,
        SignInFailureKind.server => failure.status == null
            ? l10n.authUnknownError(failure.message)
            : l10n.authServerError('${failure.status}'),
        _ => l10n.authUnknownError(failure.message),
      },
  };
}
