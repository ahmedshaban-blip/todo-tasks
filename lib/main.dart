import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/app.dart';
import 'package:todo_tasks/app/di/dependency_injection.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // The whole object graph is built and registered in one place, then handed
  // to the tree. Nothing below this line reads the container.
  final bootstrap = await configureDependencies();

  runApp(TodoTasksApp(dependencies: bootstrap.dependencies));

  // From here on the cloud looks after itself.
  bootstrap.startCloud();
}
