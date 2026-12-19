import 'package:meta/meta.dart';

/// Whether this device will actually show a reminder.
enum ReminderPermission { granted, denied, unsupported }

/// How precisely the platform will fire it. Android can refuse exact alarms on
/// its own, and the app has to say so rather than promise a time it cannot keep.
enum ReminderPrecision { exact, inexact, unsupported }

/// What the device says about reminders right now.
///
/// It is deliberately a value, not a guess: the editor shows it, the scheduler
/// acts on it, and a reminder is only ever described as delivered when
/// [canDeliver] is true.
@immutable
class ReminderAvailability {
  const ReminderAvailability({
    required this.permission,
    required this.precision,
  });

  /// A build or a platform with no local notification at all: Windows, and any
  /// phone where the plugin is missing.
  static const ReminderAvailability unsupported = ReminderAvailability(
    permission: ReminderPermission.unsupported,
    precision: ReminderPrecision.unsupported,
  );

  final ReminderPermission permission;
  final ReminderPrecision precision;

  bool get canDeliver => permission == ReminderPermission.granted;

  bool get isExact => precision == ReminderPrecision.exact;

  ReminderAvailability copyWith({
    ReminderPermission? permission,
    ReminderPrecision? precision,
  }) => ReminderAvailability(
    permission: permission ?? this.permission,
    precision: precision ?? this.precision,
  );

  @override
  bool operator ==(Object other) =>
      other is ReminderAvailability &&
      other.permission == permission &&
      other.precision == precision;

  @override
  int get hashCode => Object.hash(permission, precision);

  @override
  String toString() =>
      'ReminderAvailability(${permission.name}, ${precision.name})';
}
