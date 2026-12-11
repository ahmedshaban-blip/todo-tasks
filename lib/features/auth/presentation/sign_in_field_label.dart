import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/theme/app_colors.dart';
import 'package:todo_tasks/core/widgets/bidi_text.dart';

/// The label above a field on the sign-in card.
class SignInFieldLabel extends StatelessWidget {
  const SignInFieldLabel(this.text, {super.key});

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
