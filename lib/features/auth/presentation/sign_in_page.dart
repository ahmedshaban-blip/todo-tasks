import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/features/auth/domain/repositories/auth_gateway.dart';
import 'package:todo_tasks/features/auth/domain/usecases/sign_in.dart';
import 'package:todo_tasks/features/auth/presentation/sign_in_error_text.dart';
import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/features/settings/domain/app_settings.dart';
import 'package:todo_tasks/features/auth/presentation/sign_in_card.dart';
import 'package:todo_tasks/features/auth/presentation/sign_in_header.dart';
import 'package:todo_tasks/features/auth/presentation/cubit/sign_in_cubit.dart';
import 'package:todo_tasks/theme/extensions/app_theme_extension.dart';

/// Signing in, and making an account, in the app's own window rather than a
/// browser: same palette, same type, mirrored with the interface language.
///
/// The app is usable without this screen. It is where the cloud starts, not a
/// gate in front of the tasks.
class SignInPage extends StatefulWidget {
  const SignInPage({
    super.key,
    required this.gateway,
    required this.settings,
    this.startWithRegistration = false,
  });

  final AuthGateway gateway;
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

  late final SignInCubit _cubit = SignInCubit(
    registering: widget.startWithRegistration,
  );

  @override
  void dispose() {
    _cubit.close();
    _email.dispose();
    _password.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  bool get _workerMissing => !widget.settings.hasWorkerUrl;

  Future<void> _submit() async {
    if (_cubit.state.busy) return;
    final l10n = context.l10n;
    final email = _email.text.trim();
    final password = _password.text;

    // The same rules the server applies, checked here first so a typo does not
    // need a round trip to be told about. The server is still the one that
    // decides.
    switch (SignIn.validate(email: email, password: password)) {
      case SignInProblem.emailLooksWrong:
        _cubit.failed(l10n.emailLooksWrong);
        return;
      case SignInProblem.passwordTooShort:
        _cubit.failed(l10n.passwordTooShort);
        return;
      case null:
        break;
    }

    _cubit.started();
    final outcome = await SignIn(widget.gateway)(
      email: email,
      password: password,
      registering: _cubit.state.registering,
    );
    if (!mounted) return;
    if (outcome.isOk) {
      // The form is finished, so this is the moment the platform asks whether
      // to save the credentials: Google Password Manager and Samsung Pass both
      // work off this, and without it the prompt only appears when the screen
      // happens to be torn down.
      TextInput.finishAutofillContext();
      Navigator.of(context).pop(true);
      return;
    }
    _cubit.stopped(signInErrorText(l10n, outcome.failure!));
  }

  void _switchMode() {
    _cubit.switchedMode();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SignInCubit>.value(
      value: _cubit,
      child: BlocBuilder<SignInCubit, SignInState>(
        builder: (context, page) {
          final colors = context.colors;
          final l10n = context.l10n;
          final storageError = widget.gateway.storageError;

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
                        registering: page.registering,
                        busy: page.busy,
                        workerMissing: _workerMissing,
                        storageError: storageError,
                        error: page.error,
                        email: _email,
                        password: _password,
                        emailFocus: _emailFocus,
                        passwordFocus: _passwordFocus,
                        showPassword: page.showPassword,
                        onSubmit: () => unawaited(_submit()),
                        onTogglePassword: () => _cubit.togglePassword(),
                        onSwitchMode: _switchMode,
                      ),
                      const SizedBox(height: 14),
                      TextButton(
                        onPressed: page.busy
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
        },
      ),
    );
  }
}
