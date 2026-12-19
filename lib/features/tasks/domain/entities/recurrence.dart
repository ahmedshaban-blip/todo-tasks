/// How often a task comes back.
///
/// Deliberately four values: a full recurrence rule, a calendar and a series
/// manager are more surface than a daily list needs, and each of them would
/// have to be read, synced and tested. [none] is the default, so a task written
/// before this existed reads back as a one-off.
enum Recurrence { none, daily, weekly, monthly }

extension RecurrenceX on Recurrence {
  bool get repeats => this != Recurrence.none;

  static Recurrence fromStorage(Object? value) {
    for (final recurrence in Recurrence.values) {
      if (recurrence.name == value) return recurrence;
    }
    return Recurrence.none;
  }
}
