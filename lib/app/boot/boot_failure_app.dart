import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/app/boot/boot_step.dart';
import 'package:todo_tasks/core/localization/l10n.dart';

/// What the person sees when a start-up step did not finish.
///
/// It says which step stopped, in plain words, and offers to try again. That is
/// the difference between being stuck on a splash screen with nothing to report
/// and being able to say exactly what the app was doing when it stopped.
class BootFailureApp extends StatelessWidget {
  const BootFailureApp({
    super.key,
    required this.failure,
    required this.onRetry,
  });

  final BootFailure failure;
  final Future<void> Function() onRetry;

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
        builder: (context) {
          final l10n = context.l10n;
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      Icons.error_outline_rounded,
                      size: 34,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      l10n.bootFailedTitle,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.bootFailedStep(bootStepLabel(l10n, failure.step)),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: () => onRetry(),
                      child: Text(l10n.bootRetry),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// The step, named the way a person would name it.
String bootStepLabel(AppLocalizations l10n, BootStep step) {
  return switch (step) {
    BootStep.folder => l10n.bootStepFolder,
    BootStep.settings => l10n.bootStepSettings,
    BootStep.signIn => l10n.bootStepSignIn,
    BootStep.tasks => l10n.bootStepTasks,
    BootStep.archive => l10n.bootStepArchive,
    BootStep.unknown => l10n.bootStepUnknown,
  };
}
