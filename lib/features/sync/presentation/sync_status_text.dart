import 'package:todo_tasks/features/sync/domain/entities/models.dart';
import 'package:todo_tasks/features/sync/presentation/sync_controller.dart';
import 'package:todo_tasks/core/utils/date_x.dart';
import 'package:todo_tasks/core/localization/l10n.dart';

/// The short label on the status indicator.
String syncPhaseLabel(AppLocalizations l10n, SyncStatus status) {
  return switch (status.phase) {
    SyncPhase.signedOut => l10n.syncSignedOut,
    // Signed in, but no sync has finished yet: saying "Synced" before the
    // first one would be a claim the app has not earned.
    SyncPhase.idle =>
      status.lastSyncedAt == null ? l10n.syncNever : l10n.syncSynced,
    SyncPhase.syncing => l10n.syncSyncing,
    SyncPhase.offline => l10n.syncOffline,
    SyncPhase.error => l10n.syncError,
  };
}

/// The reason, in words. A failure always says why, in the server's own terms
/// where it gave any: that is the difference between an honest status line and
/// a red dot.
String syncStatusDetail(
  AppLocalizations l10n,
  SyncStatus status, {
  required bool arabic,
}) {
  if (status.hasProblem) {
    final detail = status.detail;
    return switch (status.failure) {
      SyncFailure.offline => l10n.authOffline,
      SyncFailure.sessionEnded => l10n.authSessionEnded,
      SyncFailure.notConfigured => l10n.authNotConfigured,
      _ => l10n.syncFailedBecause(
        detail == null || detail.isEmpty ? '?' : detail,
      ),
    };
  }
  if (status.phase == SyncPhase.idle) {
    final at = status.lastSyncedAt;
    if (at == null) return l10n.syncNever;
    final local = at.toLocal();
    return l10n.syncLastAt(
      DateNames.fullDate(local, arabic: arabic),
      '${local.hour.toString().padLeft(2, '0')}:'
      '${local.minute.toString().padLeft(2, '0')}',
    );
  }
  if (status.phase == SyncPhase.syncing) return l10n.syncSyncing;
  return l10n.syncSignedOut;
}

/// What went wrong at sign-in, said plainly.
///
/// The server answers a wrong password and an unknown email with the same code
/// on purpose, so the app cannot tell them apart either, and does not pretend
/// to. Everything else gets its own sentence instead of one generic failure.
String cloudErrorText(AppLocalizations l10n, CloudException error) {
  return switch (error.code) {
    'invalid_credentials' => l10n.authWrongCredentials,
    'email_taken' => l10n.authEmailTaken,
    'weak_password' => l10n.authWeakPassword,
    'invalid_email' => l10n.authInvalidEmail,
    'session_ended' ||
    'invalid_refresh_token' ||
    'token_expired' ||
    'invalid_token' ||
    'missing_token' ||
    'signed_out' => l10n.authSessionEnded,
    'server_misconfigured' => l10n.authServerMisconfigured,
    'not_configured' => l10n.authNotConfigured,
    _ => switch (error.kind) {
      CloudErrorKind.offline => l10n.authOffline,
      CloudErrorKind.server =>
        error.status == null
            ? l10n.authUnknownError(error.message)
            : l10n.authServerError('${error.status}'),
      _ => l10n.authUnknownError(error.message),
    },
  };
}
