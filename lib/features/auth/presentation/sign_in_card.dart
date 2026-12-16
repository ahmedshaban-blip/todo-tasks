import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/shared/widgets/inputs/bidi_text.dart';
import 'package:todo_tasks/features/auth/presentation/sign_in_fields.dart';
import 'package:todo_tasks/features/auth/presentation/sign_in_notice.dart';
import 'package:todo_tasks/theme/extensions/app_theme_extension.dart';

/// The card: what the page is for, the two fields, and the two buttons.
class SignInCard extends StatelessWidget {
  const SignInCard({
    super.key,
    required this.registering,
    required this.busy,
    required this.workerMissing,
    required this.storageError,
    required this.error,
    required this.email,
    required this.password,
    required this.emailFocus,
    required this.passwordFocus,
    required this.showPassword,
    required this.onSubmit,
    required this.onTogglePassword,
    required this.onSwitchMode,
  });

  final bool registering;
  final bool busy;
  final bool workerMissing;
  final String? storageError;
  final String? error;
  final TextEditingController email;
  final TextEditingController password;
  final FocusNode emailFocus;
  final FocusNode passwordFocus;
  final bool showPassword;
  final VoidCallback onSubmit;
  final VoidCallback onTogglePassword;
  final VoidCallback onSwitchMode;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;

    final errorText = error;

    Future<void> submit() async => onSubmit();
    final void Function() switchMode = onSwitchMode;

    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(24, 22, 24, 22),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      // One autofill context for the form: the platform reads the hints of
      // every field inside it, and offers to save when the context finishes.
      child: AutofillGroup(
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          BidiText(
            registering ? l10n.registerTitle : l10n.signInTitle,
            style: textTheme.headlineSmall,
          ),
          const SizedBox(height: 6),
          BidiText(
            registering ? l10n.registerSubtitle : l10n.signInSubtitle,
            softWrap: true,
            style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: 20),
          if (workerMissing) ...<Widget>[
            SignInNotice(
              icon: Icons.settings_ethernet,
              message: l10n.authNotConfigured,
              color: colors.warning,
              background: colors.warningSubtle,
            ),
            const SizedBox(height: 14),
          ],
          if (storageError != null) ...<Widget>[
            SignInNotice(
              icon: Icons.lock_outline,
              message: l10n.syncStorageUnavailable,
              color: colors.warning,
              background: colors.warningSubtle,
            ),
            const SizedBox(height: 14),
          ],
          if (errorText != null) ...<Widget>[
            SignInNotice(
              icon: Icons.error_outline_rounded,
              message: errorText,
              color: colors.error,
              background: colors.errorSubtle,
            ),
            const SizedBox(height: 14),
          ],
          SignInFields(
            busy: busy,
            registering: registering,
            email: email,
            password: password,
            emailFocus: emailFocus,
            passwordFocus: passwordFocus,
            showPassword: showPassword,
            onSubmit: submit,
            onTogglePassword: onTogglePassword,
          ),
          const SizedBox(height: 20),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colors.primary,
              foregroundColor: colors.onPrimary,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: busy ? null : () => unawaited(submit()),
            child: busy
                ? SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: colors.onPrimary,
                    ),
                  )
                : Text(registering ? l10n.registerAction : l10n.signInAction),
          ),
          const SizedBox(height: 6),
          TextButton(
            onPressed: busy ? null : switchMode,
            child: Text(
              registering ? l10n.switchToSignIn : l10n.switchToRegister,
            ),
          ),
        ],
        ),
      ),
    );
  }
}
