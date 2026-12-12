import 'package:todo_tasks/core/utils/arabic_text.dart';
import 'package:todo_tasks/core/utils/date_x.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';

part 'quick_add_dates.dart';
part 'quick_add_names.dart';
part 'quick_add_rules.dart';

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

/// Reads a date, a priority and tags out of one typed line, in Arabic or
/// English, and leaves the rest as the task title.
///
/// Examples:
///   "اتصل بالبنك بكرة #فلوس !2"  -> tomorrow, medium priority, tag فلوس
///   "pay the bill due 15/12"     -> due 15 December
///   "review the deck in 3 days"  -> scheduled three days out
class QuickAddParser {
  const QuickAddParser();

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
    for (var index = 0; index < _compiledRules.length; index++) {
      final match = _compiledRules[index].firstMatch(trimmed);
      if (match == null || match.start != 0) continue;
      final date = _dateRules[index].resolve(match, today);
      if (date == null) continue;
      return _FoundDate(date, ' ${trimmed.substring(match.end)}');
    }
    return null;
  }

  _FoundDate? _takeDate(String text, DateTime today) {
    for (var index = 0; index < _compiledRules.length; index++) {
      final match = _compiledRules[index].firstMatch(text);
      if (match == null) continue;
      final date = _dateRules[index].resolve(match, today);
      if (date == null) continue;
      final remaining =
          '${text.substring(0, match.start)} ${text.substring(match.end)}';
      return _FoundDate(date, remaining);
    }
    return null;
  }


}
