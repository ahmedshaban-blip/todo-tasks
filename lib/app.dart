import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/features/sync/domain/cloud_services.dart';
import 'package:todo_tasks/core/services/clock.dart';
import 'package:todo_tasks/features/tasks/data/task_repository.dart';
import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/app/di/app_scope.dart';
import 'package:todo_tasks/features/settings/domain/app_settings.dart';
import 'package:todo_tasks/theme/app_theme.dart';
import 'package:todo_tasks/core/services/file_dialogs.dart';
import 'package:todo_tasks/features/shell/presentation/app_shell.dart';
import 'package:todo_tasks/features/tasks/presentation/cubit/tasks_cubit.dart';

class TodoTasksApp extends StatelessWidget {
  const TodoTasksApp({
    super.key,
    required this.repository,
    required this.settings,
    required this.files,
    required this.clock,
    this.cloud,
  });

  final TaskRepository repository;
  final AppSettings settings;
  final FileDialogs files;
  final Clock clock;

  /// Null when this build has no cloud: the account row is absent and the app
  /// behaves exactly as it did before the cloud existed.
  final CloudServices? cloud;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<TasksCubit>(
      create: (context) => TasksCubit(repository),
      child: ListenableBuilder(
        listenable: settings,
      builder: (context, _) {
        final locale = settings.resolveLocale();
        final arabic = locale.languageCode == 'ar';
        return MaterialApp(
          title: 'Todo Tasks',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.build(brightness: Brightness.light, arabic: arabic),
          darkTheme: AppTheme.build(brightness: Brightness.dark, arabic: arabic),
          themeMode: settings.themeMode,
          locale: locale,
          supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
          // The plural form brings the Material, Cupertino and widgets
          // delegates together, so Arabic is covered by all of them.
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
            home: AppScope(
              repository: repository,
              settings: settings,
              files: files,
              clock: clock,
              cloud: cloud,
              child: const AppShell(),
            ),
          );
        },
      ),
    );
  }
}
