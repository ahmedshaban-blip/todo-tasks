import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/app/boot/boot_step.dart';
import 'package:todo_tasks/core/localization/l10n.dart';

/// What the person sees when a start-up step did not finish.
///
/// It says which step stopped, whether it threw or ran out of time, and the
/// error's own first line, so the screen is a report and not just a mood. The
/// whole stack is in a file whose path is named here.
class BootFailureApp extends StatelessWidget {
  const BootFailureApp({
    super.key,
    required this.failure,
    required this.onRetry,
    this.detailsPath,
  });

  final BootFailure failure;
  final Future<void> Function() onRetry;

  /// Where the full report was written, or null if it could not be.
  final String? detailsPath;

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
          final theme = Theme.of(context);
          final path = detailsPath;
          return Scaffold(
            body: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.error_outline_rounded,
                        size: 34,
                        color: theme.colorScheme.error,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        l10n.bootFailedTitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        l10n.bootFailedStep(bootStepLabel(l10n, failure.step)),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        failure.kind == BootFailureKind.timedOut
                            ? l10n.bootFailedKindTimedOut
                            : l10n.bootFailedKindThrew,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: SelectableText(
                          failure.message,
                          textAlign: TextAlign.start,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontFamily: 'monospace',
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        path == null
                            ? l10n.bootFailedDetailsMissing
                            : l10n.bootFailedDetailsAt(path),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall,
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
    BootStep.container => l10n.bootStepContainer,
    BootStep.unknown => l10n.bootStepUnknown,
  };
}
