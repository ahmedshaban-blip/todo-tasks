part of 'quick_add_parser.dart';

int _arabicMonth(String name) {
  const names = <String>[
    'يناير',
    'فبراير',
    'مارس',
    'ابريل',
    'مايو',
    'يونيو',
    'يوليو',
    'اغسطس',
    'سبتمبر',
    'اكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];
  final normalised = ArabicText.normalize(name);
  for (var index = 0; index < names.length; index++) {
    if (ArabicText.normalize(names[index]) == normalised) return index + 1;
  }
  return 0;
}

int _englishMonth(String name) {
  const names = <String>[
    'january',
    'february',
    'march',
    'april',
    'may',
    'june',
    'july',
    'august',
    'september',
    'october',
    'november',
    'december',
  ];
  final lower = name.toLowerCase();
  for (var index = 0; index < names.length; index++) {
    if (names[index].startsWith(lower) || lower.startsWith(names[index])) {
      return index + 1;
    }
  }
  return 0;
}

int _englishWeekday(String name) {
  const names = <String>[
    'monday',
    'tuesday',
    'wednesday',
    'thursday',
    'friday',
    'saturday',
    'sunday',
  ];
  final lower = name.toLowerCase();
  for (var index = 0; index < names.length; index++) {
    if (names[index].startsWith(lower) || lower.startsWith(names[index])) {
      return index + 1;
    }
  }
  return 0;
}

int _arabicWeekday(String name) {
  final normalised = ArabicText.normalize(name);
  const forms = <String, int>{
    'الاثنين': 1,
    'الاتنين': 1,
    'الثلاثاء': 2,
    'التلات': 2,
    'الثلاث': 2,
    'الاربعاء': 3,
    'الاربع': 3,
    'الخميس': 4,
    'الجمعه': 5,
    'الجمعة': 5,
    'السبت': 6,
    'الاحد': 7,
    'الأحد': 7,
  };
  for (final entry in forms.entries) {
    if (ArabicText.normalize(entry.key) == normalised) return entry.value;
  }
  return 0;
}

/// The next time [weekday] comes round, always in the future: asking for
/// Friday on a Friday means the Friday a week away.
DateTime? _nextWeekday(DateTime today, int weekday) {
  if (weekday < 1) return null;
  final current = DateX.dateOnly(today).weekday;
  var delta = (weekday - current) % 7;
  if (delta <= 0) delta += 7;
  return DateX.addDays(today, delta);
}
