import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/core/utils/date_x.dart';
import 'package:todo_tasks/shared/widgets/inputs/bidi_text.dart';
import 'package:todo_tasks/theme/extensions/app_theme_extension.dart';
import 'package:todo_tasks/theme/tokens/app_radius.dart';
import 'package:todo_tasks/theme/tokens/app_sizes.dart';

/// Opens a refined calendar picker: a bottom sheet on phones and a compact
/// dialog on desktop. Returns the picked day, [SmartDatePickerResult.cleared]
/// when the user taps "Clear date", or `null` when dismissed.
Future<SmartDatePickerResult?> showSmartDatePicker(
  BuildContext context, {
  required String title,
  required DateTime today,
  DateTime? initialDate,
  bool allowClear = true,
}) {
  final compact = MediaQuery.sizeOf(context).width < AppSizes.compactBreakpoint;
  final body = _SmartDatePickerBody(
    title: title,
    today: DateX.dateOnly(today),
    initialDate: initialDate == null ? null : DateX.dateOnly(initialDate),
    allowClear: allowClear,
  );

  if (compact) {
    return showModalBottomSheet<SmartDatePickerResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) => SafeArea(child: body),
    );
  }

  return showDialog<SmartDatePickerResult>(
    context: context,
    builder: (_) => Dialog(
      backgroundColor: context.colors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.cardRadius,
        side: BorderSide(color: context.colors.border),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: body,
      ),
    ),
  );
}

@immutable
class SmartDatePickerResult {
  const SmartDatePickerResult.selected(this.date) : cleared = false;
  const SmartDatePickerResult.cleared()
      : date = null,
        cleared = true;

  final DateTime? date;
  final bool cleared;
}

class _SmartDatePickerBody extends StatefulWidget {
  const _SmartDatePickerBody({
    required this.title,
    required this.today,
    this.initialDate,
    required this.allowClear,
  });

  final String title;
  final DateTime today;
  final DateTime? initialDate;
  final bool allowClear;

  @override
  State<_SmartDatePickerBody> createState() => _SmartDatePickerBodyState();
}

class _SmartDatePickerBodyState extends State<_SmartDatePickerBody> {
  late DateTime _displayedMonth = DateTime(
    (widget.initialDate ?? widget.today).year,
    (widget.initialDate ?? widget.today).month,
  );

  DateTime? get _selected => widget.initialDate;

  void _pick(DateTime day) {
    Navigator.of(context).pop(SmartDatePickerResult.selected(DateX.dateOnly(day)));
  }

  void _clear() {
    Navigator.of(context).pop(const SmartDatePickerResult.cleared());
  }

  void _shiftMonth(int delta) {
    setState(() {
      _displayedMonth = DateTime(
        _displayedMonth.year,
        _displayedMonth.month + delta,
      );
    });
  }

  DateTime _nextWeekend() {
    // Friday in Egypt (DateTime.friday == 5), or next week's if today is Fri/Sat.
    final diff = (DateTime.friday - widget.today.weekday + 7) % 7;
    return DateX.addDays(widget.today, diff == 0 ? 7 : diff);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final arabic = context.isArabicInterface;
    final textTheme = Theme.of(context).textTheme;

    final firstOfMonth = DateTime(_displayedMonth.year, _displayedMonth.month);
    final daysInMonth = DateTime(_displayedMonth.year, _displayedMonth.month + 1, 0).day;
    // Monday-first grid offset (0..6) matching DateNames.weekday.
    final leadingBlanks = firstOfMonth.weekday - 1;
    final totalCells = ((leadingBlanks + daysInMonth + 6) ~/ 7) * 7;

    final monthLabel =
        '${DateNames.month(_displayedMonth.month, arabic: arabic)} ${_displayedMonth.year}';

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.calendar_month_outlined, size: 18, color: colors.accent),
              const SizedBox(width: 8),
              Expanded(
                child: BidiText(widget.title, style: textTheme.titleSmall),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.close_rounded, size: 18),
                color: colors.textMuted,
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Quick presets row
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              _PresetChip(
                icon: Icons.today_outlined,
                label: l10n.today,
                selected: _selected != null && DateX.isSameDay(_selected!, widget.today),
                onTap: () => _pick(widget.today),
              ),
              _PresetChip(
                icon: Icons.wb_twilight_outlined,
                label: l10n.tomorrow,
                selected: _selected != null &&
                    DateX.isSameDay(_selected!, DateX.addDays(widget.today, 1)),
                onTap: () => _pick(DateX.addDays(widget.today, 1)),
              ),
              _PresetChip(
                icon: Icons.weekend_outlined,
                label: arabic ? 'نهاية الأسبوع' : 'Weekend',
                selected: _selected != null &&
                    DateX.isSameDay(_selected!, _nextWeekend()),
                onTap: () => _pick(_nextWeekend()),
              ),
              _PresetChip(
                icon: Icons.next_week_outlined,
                label: arabic ? 'الأسبوع القادم' : 'Next week',
                selected: _selected != null &&
                    DateX.isSameDay(_selected!, DateX.addDays(widget.today, 7)),
                onTap: () => _pick(DateX.addDays(widget.today, 7)),
              ),
              if (widget.allowClear && _selected != null)
                _PresetChip(
                  icon: Icons.event_busy_outlined,
                  label: l10n.clearDate,
                  selected: false,
                  onTap: _clear,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(color: colors.border, height: 1),
          const SizedBox(height: 8),
          // Month switcher
          Row(
            children: <Widget>[
              IconButton(
                onPressed: () => _shiftMonth(-1),
                icon: const Icon(Icons.chevron_left_rounded, size: 20),
                color: colors.textSecondary,
                visualDensity: VisualDensity.compact,
              ),
              Expanded(
                child: Center(
                  child: BidiText(
                    monthLabel,
                    style: textTheme.labelLarge?.copyWith(color: colors.textPrimary),
                  ),
                ),
              ),
              IconButton(
                onPressed: () => _shiftMonth(1),
                icon: const Icon(Icons.chevron_right_rounded, size: 20),
                color: colors.textSecondary,
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 4),
          // Weekday header
          Row(
            children: <Widget>[
              for (var i = 1; i <= 7; i++)
                Expanded(
                  child: Center(
                    child: Text(
                      _shortWeekday(i, arabic: arabic),
                      style: textTheme.labelSmall?.copyWith(
                        color: colors.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          // Calendar grid
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: totalCells,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
              childAspectRatio: 1.1,
            ),
            itemBuilder: (context, index) {
              final dayNumber = index - leadingBlanks + 1;
              if (dayNumber < 1 || dayNumber > daysInMonth) {
                return const SizedBox.shrink();
              }
              final date = DateTime(_displayedMonth.year, _displayedMonth.month, dayNumber);
              final isToday = DateX.isSameDay(date, widget.today);
              final isSelected = _selected != null && DateX.isSameDay(date, _selected!);
              final isPast = DateX.daysBetween(widget.today, date) < 0;

              return Material(
                color: isSelected
                    ? colors.primary
                    : isToday
                    ? colors.selected
                    : Colors.transparent,
                borderRadius: AppRadius.smallRadius,
                child: InkWell(
                  onTap: () => _pick(date),
                  borderRadius: AppRadius.smallRadius,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: AppRadius.smallRadius,
                      border: isToday && !isSelected
                          ? Border.all(color: colors.accent, width: 1.2)
                          : null,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$dayNumber',
                      style: textTheme.bodySmall?.copyWith(
                        color: isSelected
                            ? colors.onPrimary
                            : isPast
                            ? colors.textMuted
                            : colors.textPrimary,
                        fontWeight: isSelected || isToday
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  String _shortWeekday(int weekday, {required bool arabic}) {
    const ar = <String>['ن', 'ث', 'ر', 'خ', 'ج', 'س', 'ح'];
    const en = <String>['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return (arabic ? ar : en)[(weekday - 1).clamp(0, 6)];
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.pillRadius,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsetsDirectional.fromSTEB(9, 6, 10, 6),
        decoration: BoxDecoration(
          color: selected ? colors.selected : colors.surfaceSubtle,
          borderRadius: AppRadius.pillRadius,
          border: Border.all(
            color: selected ? colors.accent : colors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              icon,
              size: 13.5,
              color: selected ? colors.accent : colors.textSecondary,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: textTheme.labelSmall?.copyWith(
                color: selected ? colors.textPrimary : colors.textSecondary,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
