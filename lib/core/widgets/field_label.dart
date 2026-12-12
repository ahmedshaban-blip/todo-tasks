import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/theme/app_colors.dart';

/// A caption that sits above a text field.
///
/// A field's own label floats into the border gap, and on the hairline border
/// that gap is nearly invisible, so the label reads differently depending on
/// whether the field has focus. A caption never moves: the same place on every
/// field, focused or not, single line or multi line.
class FieldLabel extends StatelessWidget {
  const FieldLabel({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 2, bottom: 6),
      child: Text(
        text,
        style: textTheme.bodySmall?.copyWith(
          color: colors.textSecondary,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
