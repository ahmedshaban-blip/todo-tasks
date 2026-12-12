part of 'quick_add_parser.dart';

class _DateRule {
  const _DateRule(this.pattern, this.resolve);

  final String pattern;
  final DateTime? Function(RegExpMatch match, DateTime today) resolve;
}

class _FoundDate {
  const _FoundDate(this.date, this.text);

  final DateTime date;
  final String text;
}

const String _d = r'[0-9٠-٩۰-۹]';
const String _connector = r'(?:(?:on|at|by|for|في|يوم)\s+)?';

/// Wraps a date phrase so it only matches as whole words, and lets an
/// optional connector ("on", "في", "يوم") be part of the match.
String _rule(String body) => '(?<![\\p{L}])$_connector(?:$body)(?![\\p{L}])';

final List<_DateRule> _dateRules = <_DateRule>[
  // 2026-12-15
  _DateRule(
    '(?<![\\p{L}\\p{N}])($_d{4})[-/]($_d{1,2})[-/]($_d{1,2})(?![\\p{L}\\p{N}])',
    (m, today) => _makeDate(m.group(1)!, m.group(2)!, m.group(3)!),
  ),
  // 15/12/2026 or 15-12-2026, day first
  _DateRule(
    '(?<![\\p{L}\\p{N}])($_d{1,2})[-/]($_d{1,2})[-/]($_d{4})(?![\\p{L}\\p{N}])',
    (m, today) => _makeDate(m.group(3)!, m.group(2)!, m.group(1)!),
  ),
  // 15/12, day first, this year unless that day has passed
  _DateRule(
    '(?<![\\p{L}\\p{N}])($_d{1,2})/(?!$_d+[-/])($_d{1,2})(?![\\p{L}\\p{N}/])',
    (m, today) => _makeDateThisYear(m.group(1)!, m.group(2)!, today),
  ),
  // 15 ديسمبر 2026
  _DateRule(
    '(?<![\\p{L}])($_d{1,2})\\s+'
    '(يناير|فبراير|مارس|ابريل|أبريل|مايو|يونيو|يوليو|اغسطس|أغسطس|سبتمبر|اكتوبر|أكتوبر|نوفمبر|ديسمبر)'
    '(?:\\s+($_d{4}))?(?![\\p{L}])',
    (m, today) => _makeDateNamed(
      m.group(3),
      _arabicMonth(m.group(2)!),
      m.group(1)!,
      today,
    ),
  ),
  // 15 December 2026 / 15 dec
  _DateRule(
    '(?<![\\p{L}])($_d{1,2})\\s+'
    '(jan(?:uary)?|feb(?:ruary)?|mar(?:ch)?|apr(?:il)?|may|jun(?:e)?|jul(?:y)?'
    '|aug(?:ust)?|sep(?:t)?(?:ember)?|oct(?:ober)?|nov(?:ember)?|dec(?:ember)?)\\.?'
    '(?:\\s*,?\\s*($_d{4}))?(?![\\p{L}])',
    (m, today) => _makeDateNamed(
      m.group(3),
      _englishMonth(m.group(2)!),
      m.group(1)!,
      today,
    ),
  ),
  // December 15 / dec 15, 2026
  _DateRule(
    '(?<![\\p{L}])'
    '(jan(?:uary)?|feb(?:ruary)?|mar(?:ch)?|apr(?:il)?|may|jun(?:e)?|jul(?:y)?'
    '|aug(?:ust)?|sep(?:t)?(?:ember)?|oct(?:ober)?|nov(?:ember)?|dec(?:ember)?)\\.?\\s+'
    '($_d{1,2})(?:\\s*,?\\s*($_d{4}))?(?![\\p{L}])',
    (m, today) => _makeDateNamed(
      m.group(3),
      _englishMonth(m.group(1)!),
      m.group(2)!,
      today,
    ),
  ),
  // day after tomorrow / بعد بكرة
  _DateRule(
    _rule(
      'بعد\\s+بكرة|بعد\\s+بكره|بعد\\s+غد|بعد\\s+غدا|day\\s+after\\s+tomorrow',
    ),
    (m, today) => DateX.addDays(today, 2),
  ),
  // in 3 days / بعد ٣ أيام
  _DateRule(
    _rule(
      'بعد\\s+($_d+)\\s*(?:ايام|أيام|يوم|يومين)'
      '|in\\s+($_d+)\\s+days?|after\\s+($_d+)\\s+days?',
    ),
    (m, today) => _addDays(today, _firstNumber(m)),
  ),
  // in 3 weeks / بعد ٣ أسابيع
  _DateRule(
    _rule(
      'بعد\\s+($_d+)\\s*(?:اسابيع|أسابيع|اسبوع|أسبوع)'
      '|in\\s+($_d+)\\s+weeks?|after\\s+($_d+)\\s+weeks?',
    ),
    (m, today) => _addDays(today, _firstNumber(m) * 7),
  ),
  // in two weeks / بعد أسبوعين
  _DateRule(
    _rule('بعد\\s+اسبوعين|بعد\\s+أسبوعين|in\\s+two\\s+weeks|in\\s+2\\s+weeks'),
    (m, today) => DateX.addDays(today, 14),
  ),
  // next week / الأسبوع الجاي / بعد أسبوع
  _DateRule(
    _rule(
      'next\\s+week|in\\s+a\\s+week|بعد\\s+اسبوع|بعد\\s+أسبوع'
      '|الاسبوع\\s+الجاي|الأسبوع\\s+الجاي|الاسبوع\\s+القادم|الأسبوع\\s+القادم',
    ),
    (m, today) => DateX.addDays(today, 7),
  ),
  // next month / الشهر الجاي
  _DateRule(
    _rule(
      'next\\s+month|in\\s+a\\s+month|بعد\\s+شهر|الشهر\\s+الجاي|الشهر\\s+القادم',
    ),
    (m, today) => DateX.addDays(today, 30),
  ),
  // today / اليوم / النهاردة
  _DateRule(
    _rule('today|اليوم|النهاردة|النهارده|دلوقتي'),
    (m, today) => DateX.dateOnly(today),
  ),
  // tomorrow / بكرة
  _DateRule(
    _rule('tomorrow|بكرة|بكره|غدا|غدًا|غداً'),
    (m, today) => DateX.addDays(today, 1),
  ),
  // yesterday / أمس
  _DateRule(_rule('yesterday|امس|أمس'), (m, today) => DateX.addDays(today, -1)),
  // English weekdays
  _DateRule(
    _rule(
      '(monday|mon|tuesday|tue|tues|wednesday|wed|thursday|thu|thur|thurs'
      '|friday|fri|saturday|sat|sunday|sun)',
    ),
    (m, today) => _nextWeekday(today, _englishWeekday(m.group(1)!)),
  ),
  // Arabic weekdays
  _DateRule(
    _rule(
      '(الاثنين|الاتنين|الثلاثاء|التلات|الثلاث|الأربعاء|الاربع|الاربعاء'
      '|الخميس|الجمعة|الجمعه|السبت|الأحد|الاحد)',
    ),
    (m, today) => _nextWeekday(today, _arabicWeekday(m.group(1)!)),
  ),
];

final List<RegExp> _compiledRules = <RegExp>[
  for (final rule in _dateRules)
    RegExp(rule.pattern, unicode: true, caseSensitive: false),
];
