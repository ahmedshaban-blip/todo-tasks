import 'package:go_router/go_router.dart';

import 'package:todo_tasks/app/router/app_routes.dart';
import 'package:todo_tasks/features/shell/presentation/app_shell.dart';

/// Builds the app's router.
///
/// One route, because the app has one screen. The modal surfaces (task editor,
/// settings, command palette, shortcuts, confirmations) are opened as dialogs
/// over it and are centralised here as the app's entry points, so no widget
/// invents its own navigation.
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
}
