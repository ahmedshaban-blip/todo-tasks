import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:todo_tasks/core/utils/arabic_text.dart';
import 'package:todo_tasks/core/utils/date_x.dart';

void main() {
  group('ArabicText.normalize', () {
    test('folds alef forms, alef maqsura and ta marbuta', () {
      expect(ArabicText.normalize('أحمد'), ArabicText.normalize('احمد'));
      expect(ArabicText.normalize('إبراهيم'), ArabicText.normalize('ابراهيم'));
      expect(ArabicText.normalize('آدم'), ArabicText.normalize('ادم'));
      expect(ArabicText.normalize('مصطفى'), ArabicText.normalize('مصطفي'));
      expect(ArabicText.normalize('مدرسة'), ArabicText.normalize('مدرسه'));
    });

    test('strips diacritics and tatweel', () {
      expect(ArabicText.normalize('مُحَمَّد'), 'محمد');
      expect(ArabicText.normalize('مـــحمد'), 'محمد');
    });

    test('folds Arabic-Indic digits to ASCII', () {
      expect(ArabicText.normalize('٣ مهام'), '3 مهام');
      expect(ArabicText.toLatinDigits('٠١٢٣٤٥٦٧٨٩'), '0123456789');
      expect(ArabicText.toLatinDigits('۰۱۲۳'), '0123');
    });

    test('collapses whitespace and lowercases Latin', () {
      expect(ArabicText.normalize('  Buy   Milk '), 'buy milk');
    });
  });

  group('ArabicText.matches', () {
    test('matches across letter-form differences', () {
      expect(ArabicText.matches('سيارة جديدة', 'سياره'), isTrue);
      expect(ArabicText.matches('اجتماع الأحد', 'الاحد'), isTrue);
      expect(ArabicText.matches('مُحَمَّد', 'محمد'), isTrue);
    });

    test('an empty query matches anything', () {
      expect(ArabicText.matches('anything', '  '), isTrue);
    });
  });

  group('ArabicText.directionOf', () {
    test('reads the direction from the first strong character', () {
      expect(ArabicText.directionOf('اشتري لبن'), TextDirection.rtl);
      expect(ArabicText.directionOf('Buy milk'), TextDirection.ltr);
      expect(ArabicText.directionOf('123'), TextDirection.ltr);
      expect(ArabicText.directionOf(''), TextDirection.ltr);
    });

    test('skips leading punctuation and digits', () {
      expect(ArabicText.directionOf('«اشتري لبن»'), TextDirection.rtl);
      expect(ArabicText.directionOf('3 مهام'), TextDirection.rtl);
      expect(ArabicText.directionOf('- Buy milk'), TextDirection.ltr);
    });

    test('a Latin word inside Arabic does not flip the line', () {
      expect(
        ArabicText.directionOf('راجع الـ Flutter project'),
        TextDirection.rtl,
      );
    });

    test('isolate wraps text in first-strong isolate characters', () {
      expect(ArabicText.isolate('3'), '\u20683\u2069');
    });
  });

  group('DateX', () {
    test('drops the time of day', () {
      expect(
        DateX.dateOnly(DateTime(2026, 12, 8, 23, 59)),
        DateTime(2026, 12, 8),
      );
    });

    test('counts whole days between dates', () {
      expect(
        DateX.daysBetween(DateTime(2026, 12, 5), DateTime(2026, 12, 8)),
        3,
      );
      expect(
        DateX.daysBetween(DateTime(2026, 12, 8, 23), DateTime(2026, 12, 9, 1)),
        1,
      );
    });

    test('encodes and decodes dates', () {
      expect(DateX.encode(DateTime(2026, 1, 5)), '2026-01-05');
      expect(DateX.encode(null), isNull);
      expect(DateX.decode('2026-01-05'), DateTime(2026, 1, 5));
      expect(DateX.decode('not a date'), isNull);
      expect(DateX.decode(42), isNull);
    });
  });

  group('DateNames', () {
    test('spells dates out in both languages, never numerically', () {
      final date = DateTime(2026, 12, 8);
      expect(DateNames.fullDate(date, arabic: true), '8 ديسمبر 2026');
      expect(DateNames.fullDate(date, arabic: false), '8 December 2026');
      expect(DateNames.dayAndMonth(date, arabic: true), '8 ديسمبر');
    });

    test('names every month in Arabic', () {
      expect(DateNames.month(1, arabic: true), 'يناير');
      expect(DateNames.month(12, arabic: true), 'ديسمبر');
      expect(DateNames.arabicMonths.length, 12);
    });

    test('names weekdays from 1 (Monday) to 7 (Sunday)', () {
      expect(DateNames.weekday(1, arabic: true), 'الاثنين');
      expect(DateNames.weekday(5, arabic: true), 'الجمعة');
      expect(DateNames.weekday(7, arabic: false), 'Sunday');
    });
  });
}
