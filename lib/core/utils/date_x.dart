/// Date helpers. The app works in whole days, so dates are normalised to local
/// midnight and compared as calendar days, never as instants.
class DateX {
  const DateX._();

  static DateTime dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  static DateTime? dateOnlyOrNull(DateTime? value) =>
      value == null ? null : dateOnly(value);

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Whole days from [from] to [to]; negative when [to] is earlier.
  static int daysBetween(DateTime from, DateTime to) =>
      dateOnly(to).difference(dateOnly(from)).inDays;

  static DateTime addDays(DateTime value, int days) =>
      dateOnly(value).add(Duration(days: days));

  /// Encodes a date as `yyyy-mm-dd`, or null when there is no date.
  static String? encode(DateTime? value) {
    if (value == null) return null;
    final d = dateOnly(value);
    final month = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$month-$day';
  }

  static DateTime? decode(Object? value) {
    if (value is! String || value.isEmpty) return null;
    final parsed = DateTime.tryParse(value);
    return parsed == null ? null : dateOnly(parsed);
  }
}

/// Month and weekday names, kept in the app so date labels never depend on
/// platform locale data being loaded. Egyptian month names, in order.
class DateNames {
  const DateNames._();

  static const List<String> arabicMonths = <String>[
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  static const List<String> englishMonths = <String>[
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  /// Monday-first weekday names.
  static const List<String> arabicWeekdays = <String>[
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];

  static const List<String> englishWeekdays = <String>[
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static String month(int month, {required bool arabic}) =>
      (arabic ? arabicMonths : englishMonths)[(month - 1).clamp(0, 11)];

  static String weekday(int weekday, {required bool arabic}) =>
      (arabic ? arabicWeekdays : englishWeekdays)[(weekday - 1).clamp(0, 6)];

  /// "8 ديسمبر 2026" in Arabic, "8 December 2026" in English. Never a numeric
  /// date, so a reader can never mistake the day for the month.
  static String fullDate(DateTime date, {required bool arabic}) =>
      '${date.day} ${month(date.month, arabic: arabic)} ${date.year}';

  /// "8 ديسمبر" / "8 December", for rows where the year is obvious.
  static String dayAndMonth(DateTime date, {required bool arabic}) =>
      '${date.day} ${month(date.month, arabic: arabic)}';
}
