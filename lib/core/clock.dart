/// A clock the app reads the current time from.
///
/// Everything that needs "now" takes a [Clock] instead of calling
/// [DateTime.now] directly, so tests can pin the time and so views such as
/// "Today" and "Overdue" are deterministic.
class Clock {
  const Clock();

  DateTime now() => DateTime.now();
}

/// A clock frozen at a fixed instant, with a setter for tests that need to
/// move time forward.
class FixedClock extends Clock {
  FixedClock(this._now);

  DateTime _now;

  @override
  DateTime now() => _now;

  void setNow(DateTime value) => _now = value;

  void advance(Duration by) => _now = _now.add(by);
}
