import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/shared/widgets/inputs/bidi_text.dart';
import 'package:todo_tasks/theme/tokens/app_radius.dart';
import 'package:todo_tasks/theme/extensions/app_theme_extension.dart';

class TaskDragFeedback extends StatelessWidget {
  const TaskDragFeedback({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      constraints: const BoxConstraints(maxWidth: 320),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: colors.surfaceRaised,
        borderRadius: AppRadius.smallRadius,
        border: Border.all(color: colors.accent),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: colors.shadow,
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: BidiText(
        title,
        maxLines: 1,
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    );
  }
}
