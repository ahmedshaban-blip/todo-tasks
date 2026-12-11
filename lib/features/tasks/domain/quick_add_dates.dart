part of 'quick_add_parser.dart';

String _cleanTitle(String text) {
  var value = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  value = value.replaceAll(RegExp(r'^[,;:\-–—،]+'), '').trim();
  value = value.replaceAll(RegExp(r'[,;:\-–—،]+$'), '').trim();
  return value;
}

bool _isDigit(int codeUnit) => codeUnit >= 0x30 && codeUnit <= 0x39;

int _firstNumber(RegExpMatch match) {
  for (var group = 1; group <= match.groupCount; group++) {
    final value = match.group(group);
    if (value == null || value.isEmpty) continue;
    final parsed = int.tryParse(ArabicText.toLatinDigits(value));
    if (parsed != null) return parsed;
  }
  return 0;
}

DateTime? _addDays(DateTime today, int days) =>
    days <= 0 ? null : DateX.addDays(today, days);

DateTime? _makeDate(String year, String month, String day) {
  final y = int.tryParse(ArabicText.toLatinDigits(year));
  final m = int.tryParse(ArabicText.toLatinDigits(month));
  final d = int.tryParse(ArabicText.toLatinDigits(day));
  if (y == null || m == null || d == null) return null;
  if (m < 1 || m > 12 || d < 1 || d > 31) return null;
  final date = DateTime(y, m, d);
  if (date.month != m || date.day != d) return null;
  return DateX.dateOnly(date);
}

DateTime? _makeDateThisYear(String day, String month, DateTime today) {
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

DateTime? _makeDateNamed(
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
