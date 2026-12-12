import 'package:flutter_test/flutter_test.dart';
import 'package:todo_tasks/features/tasks/domain/quick_add_parser.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';

void main() {
  const parser = QuickAddParser();
  // Tuesday, 8 December 2026.
  final now = DateTime(2026, 12, 8, 9, 30);

  QuickAddResult parse(String input) => parser.parse(input, now: now);

  group('dates in English', () {
    test('tomorrow', () {
      final result = parse('call the bank tomorrow');
      expect(result.title, 'call the bank');
      expect(result.scheduledDate, DateTime(2026, 12, 9));
    });

    test('in three days', () {
      expect(
        parse('review the deck in 3 days').scheduledDate,
        DateTime(2026, 12, 11),
      );
    });

    test('next week and next month', () {
      expect(parse('plan next week').scheduledDate, DateTime(2026, 12, 15));
      expect(parse('plan next month').scheduledDate, DateTime(2027, 1, 7));
    });

    test('a weekday means the next time it comes round', () {
      // Today is Tuesday, so Friday is three days away and Tuesday is seven.
      expect(parse('call mom friday').scheduledDate, DateTime(2026, 12, 11));
      expect(parse('call mom on friday').scheduledDate, DateTime(2026, 12, 11));
      expect(parse('call mom tuesday').scheduledDate, DateTime(2026, 12, 15));
    });

    test('an explicit date', () {
      expect(
        parse('pay rent 2026-12-20').scheduledDate,
        DateTime(2026, 12, 20),
      );
      expect(
        parse('pay rent 20 December').scheduledDate,
        DateTime(2026, 12, 20),
      );
      expect(parse('pay rent dec 20').scheduledDate, DateTime(2026, 12, 20));
    });

    test('day and month without a year roll into next year once passed', () {
      expect(parse('pay rent 15/12').scheduledDate, DateTime(2026, 12, 15));
      expect(parse('pay rent 5/12').scheduledDate, DateTime(2027, 12, 5));
    });

    test('a date after "due" is a due date, not a scheduled day', () {
      final result = parse('pay the bill due 15/12');
      expect(result.title, 'pay the bill');
      expect(result.dueDate, DateTime(2026, 12, 15));
      expect(result.scheduledDate, isNull);
    });
  });

  group('dates in Arabic', () {
    test('بكرة', () {
      final result = parse('اتصل بالبنك بكرة');
      expect(result.title, 'اتصل بالبنك');
      expect(result.scheduledDate, DateTime(2026, 12, 9));
    });

    test('بعد بكرة', () {
      expect(
        parse('سلم التقرير بعد بكرة').scheduledDate,
        DateTime(2026, 12, 10),
      );
    });

    test('بعد ٣ أيام with Arabic-Indic digits', () {
      final result = parse('اشتري لبن بعد ٣ أيام');
      expect(result.title, 'اشتري لبن');
      expect(result.scheduledDate, DateTime(2026, 12, 11));
    });

    test('بعد 3 ايام with ASCII digits', () {
      expect(
        parse('اشتري لبن بعد 3 ايام').scheduledDate,
        DateTime(2026, 12, 11),
      );
    });

    test('الأسبوع الجاي and الشهر الجاي', () {
      expect(
        parse('راجع الخطة الأسبوع الجاي').scheduledDate,
        DateTime(2026, 12, 15),
      );
      expect(
        parse('راجع الخطة الشهر الجاي').scheduledDate,
        DateTime(2027, 1, 7),
      );
    });

    test('weekday names', () {
      expect(parse('مقابلة الجمعة').scheduledDate, DateTime(2026, 12, 11));
      expect(parse('مقابلة يوم الجمعة').scheduledDate, DateTime(2026, 12, 11));
      expect(parse('مقابلة السبت').scheduledDate, DateTime(2026, 12, 12));
    });

    test('an explicit Arabic date', () {
      expect(parse('تقرير 15 ديسمبر').scheduledDate, DateTime(2026, 12, 15));
      expect(
        parse('تقرير 15 ديسمبر 2027').scheduledDate,
        DateTime(2027, 12, 15),
      );
    });

    test('a due date written with مستحق', () {
      final result = parse('تقرير مستحق 15 ديسمبر');
      expect(result.title, 'تقرير');
      expect(result.dueDate, DateTime(2026, 12, 15));
    });

    test('today and yesterday', () {
      expect(parse('مكالمة اليوم').scheduledDate, DateTime(2026, 12, 8));
      expect(parse('مكالمة أمس').scheduledDate, DateTime(2026, 12, 7));
    });
  });

  group('tags and priority', () {
    test('reads a tag and a medium priority marker', () {
      final result = parse('buy milk #shopping !2');
      expect(result.title, 'buy milk');
      expect(result.tags, <String>['shopping']);
      expect(result.priority, TaskPriority.medium);
    });

    test('repeated exclamation marks raise the priority', () {
      expect(parse('fix the build !').priority, TaskPriority.low);
      expect(parse('fix the build !!').priority, TaskPriority.medium);
      expect(parse('fix the build !!!').priority, TaskPriority.high);
      expect(parse('fix the build !1').priority, TaskPriority.high);
      expect(parse('fix the build !3').priority, TaskPriority.low);
    });

    test('an exclamation inside a word is not a priority', () {
      expect(parse('ship it!').priority, TaskPriority.none);
      expect(parse('ship it!').title, 'ship it!');
    });

    test('Arabic tags work', () {
      final result = parse('اتصل بأمي #عائلة');
      expect(result.tags, <String>['عائلة']);
      expect(result.title, 'اتصل بأمي');
    });
  });

  group('plain text', () {
    test('a title with no date is left alone', () {
      final result = parse('write the report');
      expect(result.title, 'write the report');
      expect(result.hasDate, isFalse);
      expect(result.priority, TaskPriority.none);
    });

    test('spacing is tidied but digits are not converted', () {
      expect(parse('  buy   2   litres  ').title, 'buy 2 litres');
      expect(parse('اشتري ٣ لبن').title, 'اشتري ٣ لبن');
    });

    test('trailing punctuation left by a removed date is trimmed', () {
      expect(parse('call mom tomorrow,').title, 'call mom');
    });

    test('a line that is only a date keeps the original text as the title', () {
      final result = parse('بكرة');
      expect(result.scheduledDate, DateTime(2026, 12, 9));
      expect(result.title, 'بكرة');
    });
  });
}
