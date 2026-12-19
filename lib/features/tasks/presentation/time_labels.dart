import 'package:todo_tasks/core/localization/app_localizations.dart';

/// Clock times, always on a twelve-hour clock.
///
/// The app never shows 20:30: a time that has to be read at a glance is easier
/// as 8:30 PM, and in Arabic as 8:30 م. Durations are not times and are not
/// formatted here.
class TimeLabels {
  const TimeLabels._();

  static String time(DateTime value, AppLocalizations l10n, {
    required bool arabic,
  }) {
    final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
    final minute = value.minute.toString().padLeft(2, '0');
    final suffix = value.hour < 12
        ? (arabic ? 'ص' : 'AM')
        : (arabic ? 'م' : 'PM');
    return '$hour:$minute $suffix';
  }
}
