import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/theme/app_colors.dart';

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 6),
      child: Text(
        text,
        style: Theme.of(context)
            .textTheme
            .labelSmall
            ?.copyWith(color: context.colors.textMuted, letterSpacing: 0.4),
      ),
    );
  }
}

/// A date field that opens the picker, with a clear button once it has a value.
