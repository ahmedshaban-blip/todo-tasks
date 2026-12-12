/// The app's routes, in one place.
///
/// The app is a single screen: the shell holds the task list, the sidebar and
/// the status bar, and everything else is a modal surface over it. So there is
/// one route, and the modals are entry points rather than routes: they keep
/// their own state, they are dismissible, and they never become a back-stack
/// entry the user did not ask for.
class AppRoutes {
  const AppRoutes._();

  /// The shell: the only route the app has.
  static const String shell = '/';

  static const String shellName = 'shell';
}
