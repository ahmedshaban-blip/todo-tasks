import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/app.dart';
import 'package:todo_tasks/app/boot/boot_failure_app.dart';
import 'package:todo_tasks/app/boot/boot_step.dart';
import 'package:todo_tasks/app/boot/startup_app.dart';
import 'package:todo_tasks/app/di/dependency_injection.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await bootAndRun();
}

/// Puts a real first frame on screen, then finishes starting up behind it.
///
/// The order is the point. Everything the app needs before it can show a task
/// is a plugin call or a file read, and any of them can be slow or wedged; when
/// they ran before the first frame, one of them not answering left the person
/// on the native splash screen with nothing to see and nothing to report. Now
/// the first frame is a screen that says it is starting, each step has its own
/// time limit, and a step that fails or runs out of time is named on screen.
Future<void> bootAndRun() async {
  runApp(const StartupApp());

  final AppBootstrap bootstrap;
  try {
    bootstrap = await configureDependencies();
  } on BootFailure catch (failure) {
    runApp(BootFailureApp(failure: failure, onRetry: bootAndRun));
    return;
  } on Object catch (error) {
    runApp(
      BootFailureApp(
        failure: BootFailure(BootStep.unknown, error),
        onRetry: bootAndRun,
      ),
    );
    return;
  }

  runApp(TodoTasksApp(dependencies: bootstrap.dependencies));

  // From here on the cloud looks after itself.
  bootstrap.startCloud();
}
