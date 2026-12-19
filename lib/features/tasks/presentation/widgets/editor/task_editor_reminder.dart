import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/features/tasks/presentation/date_labels.dart';
import 'package:todo_tasks/features/tasks/presentation/time_labels.dart';
import 'package:todo_tasks/shared/widgets/inputs/bidi_text.dart';
import 'package:todo_tasks/shared/widgets/inputs/field_label.dart';
import 'package:todo_tasks/theme/extensions/app_theme_extension.dart';
import 'package:todo_tasks/theme/tokens/app_radius.dart';

/// The optional reminder: one switch inside the editor, and the moment it will
/// fire when it is on. It never forces a time onto a task, and a task with no
/// reminder looks exactly as it did before this existed.
class TaskEditorReminder extends StatelessWidget {
  const TaskEditorReminder({
    super.key,
    required this.reminder,
    required this.today,
    required this.notice,
    required this.onToggle,
    required this.onPick,
    required this.onClear,
  });

  /// The reminder in the device's own zone, or null when there is none.
  final DateTime? reminder;
  final DateTime today;

  /// What the device will really do with it, when that is not simply "it will
  /// arrive": a refused permission, an inexact alarm, or a platform without
  /// local notifications.
  final String? notice;

  final ValueChanged<bool> onToggle;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final arabic = context.isArabicInterface;
    final value = reminder;
    final hasReminder = value != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        FieldLabel(l10n.remindMe),
        Container(
          padding: const EdgeInsetsDirectional.fromSTEB(10, 2, 6, 2),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: <Widget>[
              Icon(
                hasReminder
                    ? Icons.notifications_active_outlined
                    : Icons.notifications_none_rounded,
                size: 16,
                color: hasReminder ? colors.accent : colors.textMuted,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: InkWell(
                  onTap: hasReminder ? onPick : null,
                  borderRadius: AppRadius.smallRadius,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: BidiText(
                      hasReminder
                          ? '${DateLabels.day(value, today, l10n, arabic: arabic)}'
                                ' · ${TimeLabels.time(value, l10n, arabic: arabic)}'
                          : l10n.reminderNone,
                      maxLines: 1,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: hasReminder
                            ? colors.textPrimary
                            : colors.textMuted,
                      ),
                    ),
                  ),
                ),
              ),
              if (hasReminder)
                InkResponse(
                  onTap: onClear,
                  radius: 14,
                  child: Icon(
                    Icons.close_rounded,
                    size: 14,
                    color: colors.textMuted,
                  ),
                ),
              Switch(value: hasReminder, onChanged: onToggle),
            ],
          ),
        ),
        if (notice != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(top: 6),
            child: Text(
              notice!,
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: colors.warning),
            ),
          ),
      ],
    );
  }
}
