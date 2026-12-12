import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/shared/widgets/feedback/pill.dart';
import 'package:todo_tasks/shared/widgets/feedback/priority_flag.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/domain/quick_add_parser.dart';
import 'package:todo_tasks/features/tasks/presentation/date_labels.dart';
import 'package:todo_tasks/theme/extensions/app_theme_extension.dart';

/// The pills under the quick-add field: what the line is about to create.
/// Nothing is shown while the line is empty or says nothing usable.
class QuickAddPills extends StatelessWidget {
  const QuickAddPills({super.key, required this.preview, required this.today});

  final QuickAddResult? preview;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final arabic = context.isArabicInterface;
    final result = preview;
    final pills = <Widget>[
      if (result != null && result.scheduledDate != null)
        Pill(
          label: l10n.scheduledFor(
            DateLabels.day(result.scheduledDate!, today, l10n, arabic: arabic),
          ),
          icon: Icons.event_outlined,
          foreground: colors.info,
          background: colors.infoSubtle,
          dense: true,
        ),
      if (result != null && result.dueDate != null)
        Pill(
          label: l10n.dueOn(
            DateLabels.day(result.dueDate!, today, l10n, arabic: arabic),
          ),
          icon: Icons.flag_outlined,
          foreground: colors.warning,
          background: colors.warningSubtle,
          dense: true,
        ),
      if (result != null && result.priority != TaskPriority.none)
        PriorityFlag(
          level: result.priority.index,
          label: DateLabels.priority(result.priority, l10n),
        ),
      if (result != null)
        for (final tag in result.tags)
          Pill(
            label: '#$tag',
            foreground: colors.textSecondary,
            background: colors.surfaceSubtle,
            dense: true,
          ),
    ];

    if (pills.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(30, 0, 4, 8),
      child: Wrap(spacing: 6, runSpacing: 6, children: pills),
    );
  }
}
