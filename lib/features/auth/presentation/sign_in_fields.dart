import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/shared/widgets/inputs/bidi_text.dart';
import 'package:todo_tasks/shared/widgets/inputs/field_label.dart';
import 'package:todo_tasks/theme/extensions/app_theme_extension.dart';

/// The email and password fields, with the eye that shows the password.
class SignInFields extends StatelessWidget {
  const SignInFields({
    super.key,
    required this.busy,
    required this.email,
    required this.password,
    required this.emailFocus,
    required this.passwordFocus,
    required this.showPassword,
    required this.onSubmit,
    required this.onTogglePassword,
  });

  final bool busy;
  final TextEditingController email;
  final TextEditingController password;
  final FocusNode emailFocus;
  final FocusNode passwordFocus;
  final bool showPassword;
  final Future<void> Function() onSubmit;
  final VoidCallback onTogglePassword;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final submit = onSubmit;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        FieldLabel(l10n.emailLabel),
        const SizedBox(height: 6),
        TextField(
          controller: email,
          focusNode: emailFocus,
          enabled: !busy,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          // An address is Latin text: it reads left to right even
          // in an Arabic window.
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.left,
          autofillHints: const <String>[AutofillHints.email],
          onSubmitted: (_) => passwordFocus.requestFocus(),
          decoration: InputDecoration(hintText: l10n.emailHint, isDense: true),
        ),
        const SizedBox(height: 16),
        FieldLabel(l10n.passwordLabel),
        const SizedBox(height: 6),
        TextField(
          controller: password,
          focusNode: passwordFocus,
          enabled: !busy,
          obscureText: !showPassword,
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.left,
          autofillHints: const <String>[AutofillHints.password],
          onSubmitted: (_) => unawaited(submit()),
          decoration: InputDecoration(
            isDense: true,
            suffixIcon: IconButton(
              onPressed: () => onTogglePassword(),
              icon: Icon(
                showPassword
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
          style: textTheme.labelSmall?.copyWith(color: colors.textMuted),
        ),
      ],
    );
  }
}
