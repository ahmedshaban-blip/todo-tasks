import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/app/di/cloud_services.dart';
import 'package:todo_tasks/app/router/app_routes.dart';
import 'package:todo_tasks/app/shell/presentation/app_shell.dart';
import 'package:todo_tasks/app/shell/presentation/command_palette.dart';
import 'package:todo_tasks/app/shell/presentation/shortcuts_dialog.dart';
import 'package:todo_tasks/features/settings/domain/app_settings.dart';
import 'package:todo_tasks/features/settings/presentation/settings_dialog.dart';
import 'package:todo_tasks/features/tasks/domain/entities/backup_info.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/reminders/reminders_public.dart';
import 'package:todo_tasks/features/tasks/presentation/task_draft.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/editor/task_editor_dialog.dart';

/// The app's navigation, in one place.
///
/// The shell is the only route, because the app is a single screen. Everything
/// else is a modal surface over it, and every one of those entry points is
/// named here rather than called from a widget, so "what the app can open" has
/// one answer.
class AppRouter {
  const AppRouter._();

  static GoRouter build() {
    return GoRouter(
      initialLocation: AppRoutes.shell,
      routes: <RouteBase>[
        GoRoute(
          path: AppRoutes.shell,
          name: AppRoutes.shellName,
          builder: (context, state) => const AppShell(),
        ),
      ],
    );
  }

  /// The task editor, for a new task or an existing one.
  static Future<TaskDraft?> taskEditor(
    BuildContext context, {
    required DateTime today,
    Task? task,
    DateTime? initialScheduledDay,
    ReminderService? reminders,
  }) {
    return showTaskEditor(
      context,
      today: today,
      task: task,
      initialScheduledDay: initialScheduledDay,
      reminders: reminders,
    );
  }

  /// The clock face the reminder field opens. Material's own picker is the one
  /// every Android and Windows user already knows, so it is wrapped here
  /// rather than drawn again.
  static Future<TimeOfDay?> timePicker(
    BuildContext context, {
    required TimeOfDay initial,
  }) => showTimePicker(context: context, initialTime: initial);

  /// The settings sheet.
  static Future<void> settings(
    BuildContext context, {
    required AppSettings settings,
    required String dataDir,
    required Future<List<BackupInfo>> Function() loadBackups,
    required VoidCallback onBackupNow,
    required VoidCallback onExport,
    required VoidCallback onImport,
    required Future<void> Function(String path) onRestore,
    CloudServices? cloud,
    VoidCallback? onSignIn,
    VoidCallback? onSignOut,
    VoidCallback? onSyncNow,
  }) {
    return showSettingsDialog(
      context,
      settings: settings,
      dataDir: dataDir,
      loadBackups: loadBackups,
      onBackupNow: onBackupNow,
      onExport: onExport,
      onImport: onImport,
      onRestore: onRestore,
      cloud: cloud,
      onSignIn: onSignIn,
      onSignOut: onSignOut,
      onSyncNow: onSyncNow,
    );
  }

  /// The command palette.
  static Future<String?> commandPalette(
    BuildContext context, {
    required List<PaletteCommand> commands,
  }) {
    return showCommandPalette(context, commands: commands);
  }

  /// The keyboard shortcuts sheet.
  static Future<void> shortcuts(BuildContext context) =>
      showShortcutsDialog(context);

  /// The sign-in screen, pushed as a page rather than shown as a dialog: it is
  /// the one place the app asks for a password, and it gets the room.
  static Future<bool?> signIn(BuildContext context, {required Widget page}) {
    return Navigator.of(context)
        .push<bool>(MaterialPageRoute<bool>(builder: (_) => page));
  }
}
