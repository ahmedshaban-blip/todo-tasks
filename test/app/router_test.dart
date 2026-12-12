import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:todo_tasks/app/router/app_router.dart';
import 'package:todo_tasks/app/router/app_routes.dart';

void main() {
  group('the router', () {
    test('has the shell as its only route, at /', () {
      final router = AppRouter.build();
      addTearDown(router.dispose);

      final paths = <String>[];
      void collect(List<RouteBase> routes) {
        for (final route in routes) {
          if (route is GoRoute) {
            paths.add(route.path);
            collect(route.routes);
          }
        }
      }

      collect(router.configuration.routes);
      expect(paths, <String>[AppRoutes.shell]);
      expect(
        (router.configuration.routes.first as GoRoute).name,
        AppRoutes.shellName,
      );
    });
  });
}
