import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/features/sync/domain/cloud_services.dart';
import 'package:todo_tasks/features/sync/data/models.dart';
import 'package:todo_tasks/core/l10n/l10n.dart';
import 'package:todo_tasks/features/settings/domain/app_settings.dart';
import 'package:todo_tasks/core/theme/app_colors.dart';
import 'package:todo_tasks/features/sync/presentation/sync_status_text.dart';
import 'package:todo_tasks/features/auth/presentation/sign_in_card.dart';
import 'package:todo_tasks/features/auth/presentation/sign_in_header.dart';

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
                const SignInHeader(),
                const SizedBox(height: 26),
                SignInCard(
                  registering: _registering,
                  busy: _busy,
                  workerMissing: _workerMissing,
                  storageError: storageError,
                  error: _error,
                  email: _email,
                  password: _password,
                  emailFocus: _emailFocus,
                  passwordFocus: _passwordFocus,
                  showPassword: _showPassword,
                  onSubmit: () => unawaited(_submit()),
                  onTogglePassword: () =>
                      setState(() => _showPassword = !_showPassword),
                  onSwitchMode: _switchMode,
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
