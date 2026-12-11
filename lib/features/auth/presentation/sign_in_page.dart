import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/features/sync/domain/cloud_services.dart';
import 'package:todo_tasks/features/sync/data/models.dart';
import 'package:todo_tasks/core/app_info.dart';
import 'package:todo_tasks/core/l10n/l10n.dart';
import 'package:todo_tasks/features/settings/domain/app_settings.dart';
import 'package:todo_tasks/core/theme/app_colors.dart';
import 'package:todo_tasks/features/sync/presentation/sync_status_text.dart';
import 'package:todo_tasks/core/widgets/bidi_text.dart';

/// Signing in, and making an account, in the app's own window rather than a
/// browser: same palette, same type, mirrored with the interface language.
///
/// The app is usable without this screen. It is where the cloud starts, not a
/// gate in front of the tasks.
class SignInPage extends StatefulWidget {
  const SignInPage({
    super.key,
    required this.cloud,
    required this.settings,
    this.startWithRegistration = false,
  });

  final CloudServices cloud;
  final AppSettings settings;
  final bool startWithRegistration;

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final FocusNode _emailFocus = FocusNode(debugLabel: 'sign-in-email');
  final FocusNode _passwordFocus = FocusNode(debugLabel: 'sign-in-password');

  late bool _registering = widget.startWithRegistration;
  bool _busy = false;
  bool _showPassword = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  bool get _workerMissing => !widget.settings.hasWorkerUrl;

  Future<void> _submit() async {
    if (_busy) return;
    final l10n = context.l10n;
    final email = _email.text.trim();
    final password = _password.text;

    // The same rules the server applies, checked here so a typo does not need
    // a round trip to be told about. The server is still the one that decides.
    if (!email.contains('@') || !email.contains('.')) {
      setState(() => _error = l10n.emailLooksWrong);
      return;
    }
    if (password.length < 8) {
      setState(() => _error = l10n.passwordTooShort);
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      if (_registering) {
        await widget.cloud.sync.register(email: email, password: password);
      } else {
        await widget.cloud.sync.signIn(email: email, password: password);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on CloudException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = cloudErrorText(l10n, error);
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = l10n.authUnknownError('$error');
      });
    }
  }

  void _switchMode() {
    setState(() {
      _registering = !_registering;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final storageError = widget.cloud.session.storageError;

    return Scaffold(
      backgroundColor: colors.background,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(9),
                      child: Image.asset(
                        'assets/icon/app_icon.png',
                        width: 34,
                        height: 34,
                        filterQuality: FilterQuality.medium,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(AppInfo.name, style: textTheme.titleLarge),
                  ],
                ),
                const SizedBox(height: 26),
                Container(
                  padding: const EdgeInsetsDirectional.fromSTEB(24, 22, 24, 22),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: colors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      BidiText(
                        _registering ? l10n.registerTitle : l10n.signInTitle,
                        style: textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 6),
                      BidiText(
                        _registering
                            ? l10n.registerSubtitle
                            : l10n.signInSubtitle,
                        softWrap: true,
                        style: textTheme.bodySmall
                            ?.copyWith(color: colors.textSecondary),
                      ),
                      const SizedBox(height: 20),
                      if (_workerMissing) ...<Widget>[
                        _Notice(
                          icon: Icons.settings_ethernet,
                          message: l10n.authNotConfigured,
                          color: colors.warning,
                          background: colors.warningSubtle,
                        ),
                        const SizedBox(height: 14),
                      ],
                      if (storageError != null) ...<Widget>[
                        _Notice(
                          icon: Icons.lock_outline,
                          message: l10n.syncStorageUnavailable,
                          color: colors.warning,
                          background: colors.warningSubtle,
                        ),
                        const SizedBox(height: 14),
                      ],
                      if (_error != null) ...<Widget>[
                        _Notice(
                          icon: Icons.error_outline_rounded,
                          message: _error!,
                          color: colors.error,
                          background: colors.errorSubtle,
                        ),
                        const SizedBox(height: 14),
                      ],
                      _FieldLabel(l10n.emailLabel),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _email,
                        focusNode: _emailFocus,
                        enabled: !_busy,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        // An address is Latin text: it reads left to right even
                        // in an Arabic window.
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.left,
                        autofillHints: const <String>[AutofillHints.email],
                        onSubmitted: (_) => _passwordFocus.requestFocus(),
                        decoration: InputDecoration(
                          hintText: l10n.emailHint,
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _FieldLabel(l10n.passwordLabel),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _password,
                        focusNode: _passwordFocus,
                        enabled: !_busy,
                        obscureText: !_showPassword,
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.left,
                        autofillHints: const <String>[AutofillHints.password],
                        onSubmitted: (_) => unawaited(_submit()),
                        decoration: InputDecoration(
                          isDense: true,
                          suffixIcon: IconButton(
                            onPressed: () =>
                                setState(() => _showPassword = !_showPassword),
                            icon: Icon(
                              _showPassword
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: 17,
                            ),
                            color: colors.textMuted,
                            tooltip: l10n.passwordLabel,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      BidiText(
                        l10n.passwordHint,
                        style: textTheme.labelSmall
                            ?.copyWith(color: colors.textMuted),
                      ),
                      const SizedBox(height: 20),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: colors.primary,
                          foregroundColor: colors.onPrimary,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: _busy ? null : () => unawaited(_submit()),
                        child: _busy
                            ? SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: colors.onPrimary,
                                ),
                              )
                            : Text(
                                _registering
                                    ? l10n.registerAction
                                    : l10n.signInAction,
                              ),
                      ),
                      const SizedBox(height: 6),
                      TextButton(
                        onPressed: _busy ? null : _switchMode,
                        child: Text(
                          _registering
                              ? l10n.switchToSignIn
                              : l10n.switchToRegister,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => Navigator.of(context).maybePop(false),
                  child: Text(l10n.continueOffline),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return BidiText(
      text,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: context.colors.textMuted,
            letterSpacing: 0.3,
          ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.icon,
    required this.message,
    required this.color,
    required this.background,
  });

  final IconData icon;
  final String message;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: BidiText(
              message,
              softWrap: true,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
