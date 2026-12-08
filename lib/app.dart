import 'package:material_ui/material_ui.dart';

import 'cloud/cloud_services.dart';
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
    );
  }
}
