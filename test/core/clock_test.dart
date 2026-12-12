import 'package:flutter_test/flutter_test.dart';
import 'package:todo_tasks/core/services/clock.dart';

void main() {
  test('the real clock reads the current time', () {
    final before = DateTime.now();
    final now = const Clock().now();
    final after = DateTime.now();
    expect(now.isBefore(before), isFalse);
    expect(now.isAfter(after), isFalse);
  });

  test('a fixed clock stays put until it is moved', () {
    final clock = FixedClock(DateTime(2026, 12, 8, 9, 30));
    expect(clock.now(), DateTime(2026, 12, 8, 9, 30));
    expect(clock.now(), DateTime(2026, 12, 8, 9, 30));

    clock.advance(const Duration(hours: 2));
    expect(clock.now(), DateTime(2026, 12, 8, 11, 30));

    clock.setNow(DateTime(2027, 1, 1));
    expect(clock.now(), DateTime(2027, 1, 1));
  });

  test('a fixed clock is still a clock', () {
    const Clock plain = Clock();
    final Clock fixed = FixedClock(DateTime(2026));
    expect(plain, isA<Clock>());
    expect(fixed.now(), DateTime(2026));
  });
}
