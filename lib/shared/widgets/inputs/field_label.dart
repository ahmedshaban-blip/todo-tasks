import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/shared/widgets/inputs/bidi_text.dart';
import 'package:todo_tasks/theme/extensions/app_theme_extension.dart';

/// The caption above a field, or above a group of them.
///
/// A field's own label floats into the border gap, and on the hairline border
/// that gap is nearly invisible, so the label reads differently depending on
/// whether the field has focus. A caption never moves: the same place on every
/// field, focused or not, single line or multi line.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 6),
      child: BidiText(
        text,
        style: textTheme.bodySmall?.copyWith(
          color: colors.textSecondary,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
