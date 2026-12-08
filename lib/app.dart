import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations;
import 'package:material_ui/material_ui.dart';

import 'core/clock.dart';
import 'data/task_repository.dart';
import 'l10n/l10n.dart';
import 'state/app_scope.dart';
import 'state/app_settings.dart';
import 'theme/app_theme.dart';
import 'ui/file_dialogs.dart';
import 'ui/shell/app_shell.dart';

class TodoTasksApp extends StatelessWidget {
  const TodoTasksApp({
    super.key,
    required this.repository,
    required this.settings,
    required this.files,
    required this.clock,
  });

  final TaskRepository repository;
  final AppSettings settings;
  final FileDialogs files;
  final Clock clock;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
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
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          home: AppScope(
            repository: repository,
            settings: settings,
            files: files,
            clock: clock,
            child: const AppShell(),
          ),
        );
      },
    );
  }
}
