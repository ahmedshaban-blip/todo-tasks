import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/features/tasks/domain/entities/recurrence.dart';
import 'package:todo_tasks/shared/widgets/inputs/field_label.dart';
import 'package:todo_tasks/theme/extensions/app_theme_extension.dart';
import 'package:todo_tasks/theme/tokens/app_radius.dart';

/// How often the task comes back: four choices, inside the editor.
///
/// A repeat counts from the task's scheduled day, so with no day set the chips
/// say why they do nothing rather than storing a rule that could never fire.
class TaskEditorRepeat extends StatelessWidget {
  const TaskEditorRepeat({
    super.key,
    required this.recurrence,
    required this.hasDay,
    required this.onChanged,
  });

  final Recurrence recurrence;
  final bool hasDay;
  final ValueChanged<Recurrence> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;

    String label(Recurrence value) => switch (value) {
      Recurrence.none => l10n.repeatNone,
      Recurrence.daily => l10n.repeatDaily,
      Recurrence.weekly => l10n.repeatWeekly,
      Recurrence.monthly => l10n.repeatMonthly,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        FieldLabel(l10n.repeat),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: <Widget>[
            for (final value in Recurrence.values)
              _RepeatChip(
                selected: value == recurrence,
                label: label(value),
                onTap: hasDay ? () => onChanged(value) : null,
              ),
          ],
        ),
        if (!hasDay)
          Padding(
            padding: const EdgeInsetsDirectional.only(top: 6),
            child: Text(
              l10n.repeatNeedsDay,
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: colors.textMuted),
            ),
          ),
      ],
    );
  }
}

class _RepeatChip extends StatelessWidget {
  const _RepeatChip({
    required this.selected,
    required this.label,
    required this.onTap,
  });

  final bool selected;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.smallRadius,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsetsDirectional.fromSTEB(12, 7, 12, 7),
        decoration: BoxDecoration(
          color: selected ? colors.selected : colors.surface,
          borderRadius: AppRadius.smallRadius,
          border: Border.all(
            color: selected ? colors.accent : colors.border,
            width: selected ? 1.3 : 1,
          ),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: onTap == null
                ? colors.textMuted
                : (selected ? colors.textPrimary : colors.textSecondary),
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
