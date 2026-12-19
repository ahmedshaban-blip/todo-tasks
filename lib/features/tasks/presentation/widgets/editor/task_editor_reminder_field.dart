import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/core/utils/date_x.dart';
import 'package:todo_tasks/app/router/app_router.dart';
import 'package:todo_tasks/features/reminders/reminders_public.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/editor/smart_date_picker.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/editor/task_editor_reminder.dart';

/// The reminder control inside the editor, with the device's answer attached.
///
/// The permission is asked for here, the first time a reminder is switched on,
/// and never at app start. The notice underneath says what will really happen:
/// a reminder that is saved but cannot be shown is not reported as scheduled.
class TaskEditorReminderField extends StatefulWidget {
  const TaskEditorReminderField({
    super.key,
    required this.reminder,
    required this.today,
    required this.scheduledDay,
    required this.service,
    required this.onChanged,
  });

  /// The reminder in the device's zone, or null.
  final DateTime? reminder;
  final DateTime today;
  final DateTime? scheduledDay;
  final ReminderService? service;

  /// Null clears the reminder.
  final ValueChanged<DateTime?> onChanged;

  @override
  State<TaskEditorReminderField> createState() => _TaskEditorReminderFieldState();
}

class _TaskEditorReminderFieldState extends State<TaskEditorReminderField> {
  late ReminderAvailability _availability =
      widget.service?.availability ?? ReminderAvailability.unsupported;

  String? _notice(BuildContext context) {
    if (widget.reminder == null) return null;
    final l10n = context.l10n;
    if (_availability.permission == ReminderPermission.unsupported) {
      return l10n.reminderUnsupported;
    }
    if (!_availability.canDeliver) return l10n.reminderBlocked;
    if (!_availability.isExact) return l10n.reminderInexact;
    return null;
  }

  /// Nine in the morning on the task's own day, or tomorrow when that day has
  /// already arrived: a reminder the person has to move is still better than
  /// one that would fire in the past.
  DateTime _defaultReminder() {
    final day = widget.scheduledDay ?? widget.today;
    final target = day.isAfter(widget.today)
        ? day
        : DateX.addDays(widget.today, 1);
    return DateTime(target.year, target.month, target.day, 9);
  }

  Future<void> _toggle(bool on) async {
    if (!on) {
      widget.onChanged(null);
      return;
    }
    final service = widget.service;
    var availability = service?.availability ?? ReminderAvailability.unsupported;
    final askable =
        availability.permission != ReminderPermission.unsupported &&
        !availability.canDeliver;
    if (service != null && askable) {
      availability = await service.requestPermission();
      if (!mounted) return;
      setState(() => _availability = availability);
    }
    widget.onChanged(_defaultReminder());
  }

  Future<void> _pick() async {
    final initial = widget.reminder ?? _defaultReminder();
    final picked = await showSmartDatePicker(
      context,
      title: context.l10n.reminderPickDate,
      today: widget.today,
      initialDate: initial,
      allowClear: false,
    );
    final day = picked?.date;
    if (day == null || !mounted) return;
    final time = await AppRouter.timePicker(
      context,
      initial: TimeOfDay.fromDateTime(initial),
    );
    if (time == null) return;
    widget.onChanged(
      DateTime(day.year, day.month, day.day, time.hour, time.minute),
    );
  }

  @override
  Widget build(BuildContext context) {
    return TaskEditorReminder(
      reminder: widget.reminder,
      today: widget.today,
      notice: _notice(context),
      onToggle: (on) => unawaited(_toggle(on)),
      onPick: () => unawaited(_pick()),
      onClear: () => widget.onChanged(null),
    );
  }
}
