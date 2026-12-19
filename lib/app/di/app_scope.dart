import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/app/di/cloud_services.dart';
import 'package:todo_tasks/core/services/clock.dart';
import 'package:todo_tasks/features/tasks/data/repositories/task_repository.dart';
import 'package:todo_tasks/core/services/file_dialogs.dart';
import 'package:todo_tasks/features/settings/domain/app_settings.dart';
import 'package:todo_tasks/features/reminders/reminders_public.dart';
import 'package:todo_tasks/features/share/domain/repositories/share_intake.dart';

/// Hands the repository, settings, clock and file dialogs to the widget tree
/// once, instead of threading them through every constructor.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.repository,
    required this.settings,
    required this.settingsChanges,
    required this.files,
    required this.clock,
    this.cloud,
    this.reminders,
    this.shareIntake,
    required super.child,
  });

  final TaskRepository repository;
  final AppSettings settings;

  /// The settings as a Flutter listenable.
  final Listenable settingsChanges;
  final FileDialogs files;
  final Clock clock;

  /// Null when this build runs without a cloud at all.
  final CloudServices? cloud;

  /// The reminder subsystem, or null in a build without one.
  final ReminderController? reminders;

  /// Text shared into the app and widget taps, or null where neither exists.
  final ShareIntake? shareIntake;

  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'No AppScope above this widget.');
    return scope!;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      repository != oldWidget.repository ||
      settings != oldWidget.settings ||
      settingsChanges != oldWidget.settingsChanges ||
      files != oldWidget.files ||
      clock != oldWidget.clock ||
      cloud != oldWidget.cloud ||
      reminders != oldWidget.reminders ||
      shareIntake != oldWidget.shareIntake;
}
