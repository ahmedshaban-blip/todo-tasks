import 'package:todo_tasks/core/arabic_text.dart';
import 'package:todo_tasks/core/date_x.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';

class QuickAddResult {
  const QuickAddResult({
    required this.title,
    this.scheduledDate,
    this.dueDate,
    this.priority = TaskPriority.none,
    this.tags = const <String>[],
  });

  final String title;
  final DateTime? scheduledDate;
  final DateTime? dueDate;
  final TaskPriority priority;
  final List<String> tags;

  bool get isEmpty => title.trim().isEmpty;

  bool get hasDate => scheduledDate != null || dueDate != null;
}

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

/// Reads a date, a priority and tags out of one typed line, in Arabic or
/// English, and leaves the rest as the task title.
///
/// Examples:
///   "اتصل بالبنك بكرة #فلوس !2"  -> tomorrow, medium priority, tag فلوس
///   "pay the bill due 15/12"     -> due 15 December
///   "review the deck in 3 days"  -> scheduled three days out
class QuickAddParser {
  const QuickAddParser();

  static const String _d = r'[0-9٠-٩۰-۹]';
  static const String _connector = r'(?:(?:on|at|by|for|في|يوم)\s+)?';

  /// Wraps a date phrase so it only matches as whole words, and lets an
  /// optional connector ("on", "في", "يوم") be part of the match.
  static String _rule(String body) =>
      '(?<![\\p{L}])$_connector(?:$body)(?![\\p{L}])';

  static final List<_DateRule> _rules = <_DateRule>[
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
      _rule('بعد\\s+بكرة|بعد\\s+بكره|بعد\\s+غد|بعد\\s+غدا|day\\s+after\\s+tomorrow'),
      (m, today) => DateX.addDays(today, 2),
    ),
    // in 3 days / بعد ٣ أيام
    _DateRule(
      _rule('بعد\\s+($_d+)\\s*(?:ايام|أيام|يوم|يومين)'
          '|in\\s+($_d+)\\s+days?|after\\s+($_d+)\\s+days?'),
      (m, today) => _addDays(today, _firstNumber(m)),
    ),
    // in 3 weeks / بعد ٣ أسابيع
    _DateRule(
      _rule('بعد\\s+($_d+)\\s*(?:اسابيع|أسابيع|اسبوع|أسبوع)'
          '|in\\s+($_d+)\\s+weeks?|after\\s+($_d+)\\s+weeks?'),
      (m, today) => _addDays(today, _firstNumber(m) * 7),
    ),
    // in two weeks / بعد أسبوعين
    _DateRule(
      _rule('بعد\\s+اسبوعين|بعد\\s+أسبوعين|in\\s+two\\s+weeks|in\\s+2\\s+weeks'),
      (m, today) => DateX.addDays(today, 14),
    ),
    // next week / الأسبوع الجاي / بعد أسبوع
    _DateRule(
      _rule('next\\s+week|in\\s+a\\s+week|بعد\\s+اسبوع|بعد\\s+أسبوع'
          '|الاسبوع\\s+الجاي|الأسبوع\\s+الجاي|الاسبوع\\s+القادم|الأسبوع\\s+القادم'),
      (m, today) => DateX.addDays(today, 7),
    ),
    // next month / الشهر الجاي
    _DateRule(
      _rule('next\\s+month|in\\s+a\\s+month|بعد\\s+شهر|الشهر\\s+الجاي|الشهر\\s+القادم'),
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
    _DateRule(
      _rule('yesterday|امس|أمس'),
      (m, today) => DateX.addDays(today, -1),
    ),
    // English weekdays
    _DateRule(
      _rule('(monday|mon|tuesday|tue|tues|wednesday|wed|thursday|thu|thur|thurs'
          '|friday|fri|saturday|sat|sunday|sun)'),
      (m, today) => _nextWeekday(today, _englishWeekday(m.group(1)!)),
    ),
    // Arabic weekdays
    _DateRule(
      _rule('(الاثنين|الاتنين|الثلاثاء|التلات|الثلاث|الأربعاء|الاربع|الاربعاء'
          '|الخميس|الجمعة|الجمعه|السبت|الأحد|الاحد)'),
      (m, today) => _nextWeekday(today, _arabicWeekday(m.group(1)!)),
    ),
  ];

  static final List<RegExp> _compiled = <RegExp>[
    for (final rule in _rules)
      RegExp(rule.pattern, unicode: true, caseSensitive: false),
  ];

  QuickAddResult parse(String input, {required DateTime now}) {
    final today = DateX.dateOnly(now);
    var text = input;

    final tags = <String>[];
    text = text.replaceAllMapped(
      RegExp(r'#([\p{L}\p{N}_-]+)', unicode: true),
      (match) {
        tags.add(match.group(1)!);
        return ' ';
      },
    );

    var priority = TaskPriority.none;
    text = text.replaceAllMapped(
      RegExp(r'(?:^|\s)(!{1,3}|![1-3])(?=\s|$)', unicode: true),
      (match) {
        final token = match.group(1)!;
        final level = token.length == 2 && _isDigit(token.codeUnitAt(1))
            ? '4'.codeUnitAt(0) - token.codeUnitAt(1)
            : token.length;
        priority = switch (level) {
          1 => TaskPriority.low,
          2 => TaskPriority.medium,
          _ => TaskPriority.high,
        };
        return ' ';
      },
    );

    DateTime? dueDate;
    final due = _takeDue(text, today);
    if (due != null) {
      dueDate = due.date;
      text = due.text;
    }

    DateTime? scheduledDate;
    final scheduled = _takeDate(text, today);
    if (scheduled != null) {
      scheduledDate = scheduled.date;
      text = scheduled.text;
    }

    final title = _cleanTitle(text);
    return QuickAddResult(
      title: title.isEmpty ? input.trim() : title,
      scheduledDate: scheduledDate,
      dueDate: dueDate,
      priority: priority,
      tags: tags,
    );
  }

  /// A date written after "due", "by", "deadline", "مستحق" or "تسليم" is a due
  /// date; any other date is the day the task is planned for.
  _FoundDate? _takeDue(String text, DateTime today) {
    final marker = RegExp(
      r'(?<![\p{L}])(?:due|by|deadline|مستحق|تسليم|موعد)(?![\p{L}])\s*:?\s*',
      unicode: true,
      caseSensitive: false,
    );
    for (final match in marker.allMatches(text)) {
      final rest = text.substring(match.end);
      final found = _takeDateAtStart(rest, today);
      if (found == null) continue;
      final remaining = '${text.substring(0, match.start)} ${found.text}';
      return _FoundDate(found.date, remaining);
    }
    return null;
  }

  _FoundDate? _takeDateAtStart(String text, DateTime today) {
    final leading = text.length - text.trimLeft().length;
    final trimmed = text.substring(leading);
    for (var index = 0; index < _compiled.length; index++) {
      final match = _compiled[index].firstMatch(trimmed);
      if (match == null || match.start != 0) continue;
      final date = _rules[index].resolve(match, today);
      if (date == null) continue;
      return _FoundDate(date, ' ${trimmed.substring(match.end)}');
    }
    return null;
  }

  _FoundDate? _takeDate(String text, DateTime today) {
    for (var index = 0; index < _compiled.length; index++) {
      final match = _compiled[index].firstMatch(text);
      if (match == null) continue;
      final date = _rules[index].resolve(match, today);
      if (date == null) continue;
      final remaining =
          '${text.substring(0, match.start)} ${text.substring(match.end)}';
      return _FoundDate(date, remaining);
    }
    return null;
  }

  static String _cleanTitle(String text) {
    var value = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    value = value.replaceAll(RegExp(r'^[,;:\-–—،]+'), '').trim();
    value = value.replaceAll(RegExp(r'[,;:\-–—،]+$'), '').trim();
    return value;
  }

  static bool _isDigit(int codeUnit) => codeUnit >= 0x30 && codeUnit <= 0x39;

  static int _firstNumber(RegExpMatch match) {
    for (var group = 1; group <= match.groupCount; group++) {
      final value = match.group(group);
      if (value == null || value.isEmpty) continue;
      final parsed = int.tryParse(ArabicText.toLatinDigits(value));
      if (parsed != null) return parsed;
    }
    return 0;
  }

  static DateTime? _addDays(DateTime today, int days) =>
      days <= 0 ? null : DateX.addDays(today, days);

  static DateTime? _makeDate(String year, String month, String day) {
    final y = int.tryParse(ArabicText.toLatinDigits(year));
    final m = int.tryParse(ArabicText.toLatinDigits(month));
    final d = int.tryParse(ArabicText.toLatinDigits(day));
    if (y == null || m == null || d == null) return null;
    if (m < 1 || m > 12 || d < 1 || d > 31) return null;
    final date = DateTime(y, m, d);
    if (date.month != m || date.day != d) return null;
    return DateX.dateOnly(date);
  }

  static DateTime? _makeDateThisYear(String day, String month, DateTime today) {
    final d = int.tryParse(ArabicText.toLatinDigits(day));
    final m = int.tryParse(ArabicText.toLatinDigits(month));
    if (d == null || m == null || m < 1 || m > 12 || d < 1 || d > 31) {
      return null;
    }
    var date = DateTime(today.year, m, d);
    if (date.month != m || date.day != d) return null;
    // A day and month with no year means the next time that day comes round.
    if (DateX.dateOnly(date).isBefore(DateX.dateOnly(today))) {
      date = DateTime(today.year + 1, m, d);
    }
    return DateX.dateOnly(date);
  }

  static DateTime? _makeDateNamed(
    String? year,
    int month,
    String day,
    DateTime today,
  ) {
    if (month < 1) return null;
    final d = int.tryParse(ArabicText.toLatinDigits(day));
    if (d == null || d < 1 || d > 31) return null;
    if (year == null || year.isEmpty) {
      return _makeDateThisYear('$d', '$month', today);
    }
    return _makeDate(year, '$month', '$d');
  }

  static int _arabicMonth(String name) {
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

  static int _englishMonth(String name) {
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

  static int _englishWeekday(String name) {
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

  static int _arabicWeekday(String name) {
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
  static DateTime? _nextWeekday(DateTime today, int weekday) {
    if (weekday < 1) return null;
    final current = DateX.dateOnly(today).weekday;
    var delta = (weekday - current) % 7;
    if (delta <= 0) delta += 7;
    return DateX.addDays(today, delta);
  }
}
