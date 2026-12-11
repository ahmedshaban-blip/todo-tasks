import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/l10n/l10n.dart';
import 'package:todo_tasks/core/theme/app_colors.dart';
import 'package:todo_tasks/features/tasks/presentation/date_labels.dart';
import 'package:todo_tasks/core/widgets/bidi_text.dart';

/// A small caps label above a field.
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
class DateFieldButton extends StatelessWidget {
  const DateFieldButton({
    super.key,
    required this.label,
    required this.value,
    required this.today,
    required this.onPressed,
    this.onClear,
  });

  final String label;
  final DateTime? value;
  final DateTime today;
  final VoidCallback onPressed;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final arabic = context.isArabicInterface;
    final hasValue = value != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        FieldLabel(label),
        InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsetsDirectional.fromSTEB(10, 10, 8, 10),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: colors.border),
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.calendar_today_outlined,
                  size: 15,
                  color: hasValue ? colors.accent : colors.textMuted,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: BidiText(
                    hasValue
                        ? DateLabels.day(value!, today, l10n, arabic: arabic)
                        : l10n.noDate,
                    maxLines: 1,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: hasValue
                              ? colors.textPrimary
                              : colors.textMuted,
                        ),
                  ),
                ),
                if (hasValue && onClear != null)
                  InkResponse(
                    onTap: onClear,
                    radius: 14,
                    child: Icon(
                      Icons.close_rounded,
                      size: 14,
                      color: colors.textMuted,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
