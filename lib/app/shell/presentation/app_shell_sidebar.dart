part of 'app_shell.dart';

/// The sidebar, or the drawer when the window is a phone.
class _ShellSidebar extends StatelessWidget {
  const _ShellSidebar({
    required this.shell,
    required this.cloud,
    this.onSelectView,
  });

  final _AppShellState shell;
  final CloudServices? cloud;
  final ValueChanged<TaskView>? onSelectView;

  @override
  Widget build(BuildContext context) {
    return Sidebar(
      view: shell._view,
      counts: shell._repo.counts,
      locale: shell._settings.chosenLocale,
      isDark: Theme.of(context).brightness == Brightness.dark,
      onSelectView: onSelectView ?? shell._actions.selectView,
      onAddTask: shell._actions.createTask,
      onOpenSettings: () => unawaited(shell._dialogs.openSettings()),
      onOpenPalette: () => unawaited(shell._actions.openPalette()),
      onToggleTheme: () => unawaited(shell._actions.toggleTheme()),
      onChangeLanguage: (locale) {
        unawaited(
          shell._settings.setLanguage(switch (locale?.languageCode) {
            'ar' => AppLanguage.arabic,
            'en' => AppLanguage.english,
            _ => AppLanguage.system,
          }),
        );
      },
      cloud: cloud,
      onSignIn: cloud == null
          ? null
          : () => unawaited(shell._dialogs.openSignIn()),
      onSignOut: cloud == null
          ? null
          : () => unawaited(shell._dialogs.confirmSignOut()),
      onSyncNow: cloud == null
          ? null
          : () => unawaited(shell._dialogs.syncNow()),
    );
  }
}
