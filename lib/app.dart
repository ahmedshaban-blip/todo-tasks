import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/app/di/app_scope.dart';
import 'package:todo_tasks/app/di/dependency_injection.dart';
import 'package:todo_tasks/app/router/app_router.dart';
import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/features/tasks/presentation/cubit/tasks_cubit.dart';
import 'package:todo_tasks/theme/dark_theme.dart';
import 'package:todo_tasks/theme/light_theme.dart';
import 'package:todo_tasks/features/settings/presentation/app_settings_flutter.dart';

class TodoTasksApp extends StatefulWidget {
  const TodoTasksApp({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<TodoTasksApp> createState() => _TodoTasksAppState();
}

class _TodoTasksAppState extends State<TodoTasksApp> {
  /// Built once: a router rebuilt inside `build` would lose the stack it holds.
  late final GoRouter _router = AppRouter.build();

  /// The app's own answer to "am I in front". While it is, the sync polls; when
  /// it goes away the polling stops, and the moment it comes back the sync runs
  /// once, so a task added on the phone is here without anyone pressing
  /// anything.
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onShow: _syncInFront,
    onResume: _syncInFront,
    onHide: _syncInBackground,
    onPause: _syncInBackground,
  );

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _syncInFront() => widget.dependencies.cloud?.sync.resume();

  void _syncInBackground() => widget.dependencies.cloud?.sync.pause();

  @override
  Widget build(BuildContext context) {
    final dependencies = widget.dependencies;
    final settings = dependencies.settings;
    return BlocProvider<TasksCubit>(
      create: (context) => dependencies.createTasksCubit(),
      child: AppScope(
        repository: dependencies.repository,
        settings: settings,
        settingsChanges: dependencies.settingsChanges,
        files: dependencies.files,
        clock: dependencies.clock,
        cloud: dependencies.cloud,
        reminders: dependencies.reminders,
        shareIntake: dependencies.shareIntake,
        child: ListenableBuilder(
          listenable: dependencies.settingsChanges,
          builder: (context, _) {
            final locale = settings.resolveLocale();
            final arabic = locale.languageCode == 'ar';
            return MaterialApp.router(
              title: 'Todo Tasks',
              debugShowCheckedModeBanner: false,
              theme: lightTheme(arabic: arabic),
              darkTheme: darkTheme(arabic: arabic),
              themeMode: settings.materialThemeMode,
              locale: locale,
              supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
              // The plural form brings the Material, Cupertino and widgets
              // delegates together, so Arabic is covered by all of them.
              localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
                AppLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              routerConfig: _router,
            );
          },
        ),
      ),
    );
  }
}
