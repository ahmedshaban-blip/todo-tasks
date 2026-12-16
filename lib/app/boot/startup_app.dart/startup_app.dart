import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/localization/l10n.dart';

/// The first frame: the app is up, and it is still getting itself ready.
///
/// It exists so the very first frame never depends on a plugin answering. The
/// work behind it has its own time limits, and if one of them runs out the
/// person sees what happened instead of an unmoving splash screen.
class StartupApp extends StatelessWidget {
  const StartupApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(height: 14),
                Text(context.l10n.bootStarting),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
