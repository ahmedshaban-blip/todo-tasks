import 'package:flutter_test/flutter_test.dart';
import 'package:todo_tasks/features/tasks/domain/entities/recurrence.dart';
import 'package:todo_tasks/features/tasks/domain/recurrence_dates.dart';

void main() {
  group('monthly occurrences count from the anchor day', () {
    test('the 31st clamps in February and comes back in March', () {
      final anchor = DateTime(2026, 1, 31);
      expect(addMonthsClamped(anchor, 1), DateTime(2026, 2, 28));
      expect(addMonthsClamped(anchor, 2), DateTime(2026, 3, 31));
      expect(addMonthsClamped(anchor, 3), DateTime(2026, 4, 30));
      expect(addMonthsClamped(anchor, 4), DateTime(2026, 5, 31));
    });

    test('a leap year keeps the 29th of February', () {
      final anchor = DateTime(2028, 1, 31);
      expect(addMonthsClamped(anchor, 1), DateTime(2028, 2, 29));
      expect(addMonthsClamped(anchor, 2), DateTime(2028, 3, 31));
    });

    test('the anchor survives a year of short months', () {
      final anchor = DateTime(2026, 1, 31);
      expect(addMonthsClamped(anchor, 13), DateTime(2027, 2, 28));
      expect(addMonthsClamped(anchor, 14), DateTime(2027, 3, 31));
    });
  });

  group('the next occurrence after a day', () {
    test('daily skips to tomorrow when today is already the occurrence', () {
      expect(
        nextOccurrenceDate(
          anchor: DateTime(2026, 12, 1),
          recurrence: Recurrence.daily,
          after: DateTime(2026, 12, 8),
        ),
        DateTime(2026, 12, 9),
      );
    });

    test('daily jumps the whole missed stretch in one step', () {
      expect(
        nextOccurrenceDate(
          anchor: DateTime(2026, 12, 1),
          recurrence: Recurrence.daily,
          after: DateTime(2026, 12, 20),
        ),
        DateTime(2026, 12, 21),
      );
    });

    test('weekly keeps the weekday it started on', () {
      final anchor = DateTime(2026, 12, 1); // a Tuesday
      final next = nextOccurrenceDate(
        anchor: anchor,
        recurrence: Recurrence.weekly,
        after: DateTime(2026, 12, 8),
      );
      expect(next, DateTime(2026, 12, 15));
      expect(next!.weekday, anchor.weekday);
    });

    test('monthly from the 31st lands on the next real day', () {
      expect(
        nextOccurrenceDate(
          anchor: DateTime(2026, 1, 31),
          recurrence: Recurrence.monthly,
          after: DateTime(2026, 2, 1),
        ),
        DateTime(2026, 2, 28),
      );
      expect(
        nextOccurrenceDate(
          anchor: DateTime(2026, 1, 31),
          recurrence: Recurrence.monthly,
          after: DateTime(2026, 2, 28),
        ),
        DateTime(2026, 3, 31),
      );
    });

    test('a rule that does not repeat has no next occurrence', () {
      expect(
        nextOccurrenceDate(
          anchor: DateTime(2026, 12, 1),
          recurrence: Recurrence.none,
          after: DateTime(2026, 12, 8),
        ),
        isNull,
      );
    });

    test('an anchor in the future still yields the anchor', () {
      expect(
        nextOccurrenceDate(
          anchor: DateTime(2027, 1, 5),
          recurrence: Recurrence.daily,
          after: DateTime(2026, 12, 8),
        ),
        DateTime(2027, 1, 5),
      );
    });
  });
}
