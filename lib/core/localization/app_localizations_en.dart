// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Todo Tasks';

  @override
  String get appTagline => 'Offline task manager';

  @override
  String get sidebarViews => 'Views';

  @override
  String get navToday => 'Today';

  @override
  String get navUpcoming => 'Upcoming';

  @override
  String get navCompleted => 'Completed';

  @override
  String get navOverdue => 'Overdue';

  @override
  String get navArchived => 'Archived';

  @override
  String get searchHint => 'Search tasks';

  @override
  String searchResultsFor(String query) {
    return 'Results for “$query”';
  }

  @override
  String get searchNoResults => 'Nothing matches that search.';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get addTask => 'Add task';

  @override
  String get quickAddHint => 'Write a task, then press Enter';

  @override
  String get quickAddHelp => 'Try “call the bank tomorrow #money !2”';

  @override
  String get newTask => 'New task';

  @override
  String get editTask => 'Edit task';

  @override
  String get taskTitle => 'Title';

  @override
  String get taskNotes => 'Notes';

  @override
  String get scheduledDay => 'Scheduled day';

  @override
  String get dueDate => 'Due date';

  @override
  String get priority => 'Priority';

  @override
  String get status => 'Status';

  @override
  String get tags => 'Tags';

  @override
  String get checklist => 'Checklist';

  @override
  String get addChecklistItem => 'Add a step';

  @override
  String get addTag => 'Add a tag';

  @override
  String get notesHint => 'Anything worth remembering';

  @override
  String get titleHint => 'What needs doing?';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get archive => 'Archive';

  @override
  String get unarchive => 'Restore from archive';

  @override
  String get edit => 'Edit';

  @override
  String get undo => 'Undo';

  @override
  String get markDone => 'Mark done';

  @override
  String get markInProgress => 'Mark in progress';

  @override
  String get markCancelled => 'Mark cancelled';

  @override
  String get markNotStarted => 'Mark not started';

  @override
  String get reopen => 'Reopen';

  @override
  String get moveToToday => 'Move to today';

  @override
  String get moveToTomorrow => 'Move to tomorrow';

  @override
  String get moreActions => 'More actions';

  @override
  String get close => 'Close';

  @override
  String get pickDate => 'Pick a date';

  @override
  String get clearDate => 'Clear date';

  @override
  String get today => 'Today';

  @override
  String get tomorrow => 'Tomorrow';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get noDate => 'No date';

  @override
  String scheduledFor(String date) {
    return 'Scheduled $date';
  }

  @override
  String dueOn(String date) {
    return 'Due $date';
  }

  @override
  String completedOn(String date) {
    return 'Completed $date';
  }

  @override
  String archivedOn(String date) {
    return 'Archived $date';
  }

  @override
  String overdueSince(String date) {
    return 'Overdue since $date';
  }

  @override
  String tasksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks',
      one: '1 task',
      zero: 'No tasks',
    );
    return '$_temp0';
  }

  @override
  String daysLate(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days late',
      one: '1 day late',
    );
    return '$_temp0';
  }

  @override
  String checklistProgress(int done, int total) {
    return '$done of $total steps';
  }

  @override
  String archivedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks archived',
      one: '1 task archived',
    );
    return '$_temp0';
  }

  @override
  String get emptyToday => 'Nothing due today. Enjoy the quiet.';

  @override
  String get emptyUpcoming => 'Nothing scheduled ahead.';

  @override
  String get emptyCompleted => 'Nothing completed yet.';

  @override
  String get emptyOverdue => 'Nothing is late. Good.';

  @override
  String get emptyArchived => 'The archive is empty.';

  @override
  String get emptySearch => 'No task matches what you typed.';

  @override
  String get emptyFiltered => 'Nothing here yet.';

  @override
  String get moveAllOverdueToToday => 'Move all overdue to today';

  @override
  String get archiveAllCompleted => 'Archive all completed';

  @override
  String get confirmDeleteTitle => 'Delete this task?';

  @override
  String confirmDeleteBody(String title) {
    return '“$title” will be removed. You can undo with Ctrl+Z.';
  }

  @override
  String confirmArchiveAllTitle(int count) {
    return 'Archive $count completed tasks?';
  }

  @override
  String get confirmArchiveAllBody =>
      'They move to Archived and leave the Completed list.';

  @override
  String get taskAdded => 'Task added';

  @override
  String get taskDeleted => 'Task deleted';

  @override
  String get taskArchived => 'Task archived';

  @override
  String get taskRestored => 'Task restored';

  @override
  String get undoDone => 'Undone';

  @override
  String get movedToToday => 'Moved to today';

  @override
  String get movedToTomorrow => 'Moved to tomorrow';

  @override
  String get tasksMoved => 'Tasks moved';

  @override
  String get nothingToUndo => 'Nothing to undo';

  @override
  String get settings => 'Settings';

  @override
  String get language => 'Language';

  @override
  String get theme => 'Theme';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeSystem => 'System';

  @override
  String get autoArchive => 'Auto-archive completed tasks';

  @override
  String autoArchiveHint(int days) {
    return 'Move completed tasks to the archive after $days days';
  }

  @override
  String get backups => 'Backups';

  @override
  String get backupNow => 'Back up now';

  @override
  String get backupCreated => 'Backup created';

  @override
  String lastBackup(String date) {
    return 'Last backup: $date';
  }

  @override
  String get restoreBackup => 'Restore this backup';

  @override
  String get restoreDone => 'Backup restored';

  @override
  String get exportJson => 'Export to JSON';

  @override
  String get importJson => 'Import from JSON';

  @override
  String exportDone(String path) {
    return 'Saved to $path';
  }

  @override
  String importDone(int count) {
    return 'Imported $count tasks';
  }

  @override
  String importFailed(String error) {
    return 'Import failed: $error';
  }

  @override
  String get importReplaceTitle => 'Replace everything?';

  @override
  String importReplaceBody(int count) {
    return 'The file has $count tasks. Replace the current list, or merge them in?';
  }

  @override
  String get importReplace => 'Replace';

  @override
  String get importMerge => 'Merge';

  @override
  String dataFolder(String path) {
    return 'Data folder: $path';
  }

  @override
  String version(String version) {
    return 'Version $version';
  }

  @override
  String get saved => 'Saved';

  @override
  String get commandPalette => 'Command palette';

  @override
  String get commandHint => 'Type a command…';

  @override
  String get cmdNewTask => 'New task';

  @override
  String get cmdGoToday => 'Go to Today';

  @override
  String get cmdGoUpcoming => 'Go to Upcoming';

  @override
  String get cmdGoCompleted => 'Go to Completed';

  @override
  String get cmdGoOverdue => 'Go to Overdue';

  @override
  String get cmdGoArchived => 'Go to Archived';

  @override
  String get cmdToggleTheme => 'Toggle light and dark';

  @override
  String get cmdSwitchLanguage => 'Switch language';

  @override
  String get cmdExport => 'Export tasks to JSON';

  @override
  String get cmdImport => 'Import tasks from JSON';

  @override
  String get cmdBackupNow => 'Back up now';

  @override
  String get cmdSettings => 'Open settings';

  @override
  String get cmdShortcuts => 'Keyboard shortcuts';

  @override
  String get cmdArchiveAllCompleted => 'Archive all completed';

  @override
  String get cmdMoveOverdue => 'Move all overdue to today';

  @override
  String get shortcutsTitle => 'Keyboard shortcuts';

  @override
  String get shortcutNewTask => 'New task';

  @override
  String get shortcutSearch => 'Focus search';

  @override
  String get shortcutPalette => 'Command palette';

  @override
  String get shortcutUndo => 'Undo last change';

  @override
  String get shortcutViews => 'Switch view (1–5)';

  @override
  String get shortcutToggleDone => 'Toggle done on the selected task';

  @override
  String get shortcutEdit => 'Edit the selected task';

  @override
  String get shortcutDelete => 'Delete the selected task';

  @override
  String get shortcutMoveSelection => 'Move the selection';

  @override
  String get shortcutClose => 'Close a dialog or clear search';

  @override
  String get shortcutSettings => 'Settings';

  @override
  String get shortcutHelp => 'Show this list';

  @override
  String get statusNotStarted => 'Not started';

  @override
  String get statusInProgress => 'In progress';

  @override
  String get statusDone => 'Done';

  @override
  String get statusCancelled => 'Cancelled';

  @override
  String get priorityNone => 'None';

  @override
  String get priorityLow => 'Low';

  @override
  String get priorityMedium => 'Medium';

  @override
  String get priorityHigh => 'High';

  @override
  String get tooltipToggleDone => 'Toggle done (Space)';

  @override
  String get tooltipEdit => 'Edit (Enter)';

  @override
  String get tooltipDelete => 'Delete (Del)';

  @override
  String get titleRequired => 'A task needs a title';

  @override
  String exportFailed(String error) {
    return 'Export failed: $error';
  }

  @override
  String get account => 'Account';

  @override
  String get signIn => 'Sign in';

  @override
  String get signInTitle => 'Sign in to sync your tasks';

  @override
  String get signInSubtitle =>
      'Your tasks stay on this computer and also go to your account, so another computer can pick them up.';

  @override
  String get registerTitle => 'Create an account';

  @override
  String get registerSubtitle =>
      'One account keeps your tasks together on every computer you sign in on.';

  @override
  String get emailLabel => 'Email';

  @override
  String get emailHint => 'you@example.com';

  @override
  String get passwordLabel => 'Password';

  @override
  String get passwordHint => 'At least 8 characters';

  @override
  String get passwordTooShort => 'A password needs at least 8 characters.';

  @override
  String get emailLooksWrong => 'That email address does not look right.';

  @override
  String get signInAction => 'Sign in';

  @override
  String get registerAction => 'Create account';

  @override
  String get switchToRegister => 'No account yet? Create one';

  @override
  String get switchToSignIn => 'Already have an account? Sign in';

  @override
  String get continueOffline => 'Use without an account';

  @override
  String get signOut => 'Sign out';

  @override
  String get signOutTitle => 'Sign out?';

  @override
  String signOutBody(String email) {
    return 'This removes the tasks stored on this computer for $email, and the saved sign-in. Your tasks stay in your account and come back when you sign in again.';
  }

  @override
  String get signOutConfirm => 'Sign out and remove the local copy';

  @override
  String get signedOut =>
      'Signed out. The tasks on this computer were removed.';

  @override
  String signInSucceeded(String email) {
    return 'Signed in as $email';
  }

  @override
  String accountSignedInAs(String email) {
    return 'Signed in as $email';
  }

  @override
  String get authWrongCredentials => 'That email or password is not right.';

  @override
  String get authEmailTaken =>
      'An account with that email already exists. Sign in instead.';

  @override
  String get authWeakPassword =>
      'The server wants a password of at least 8 characters.';

  @override
  String get authInvalidEmail =>
      'The server did not accept that email address.';

  @override
  String get authSessionEnded =>
      'Your session ended. Sign in again to keep syncing.';

  @override
  String get authOffline =>
      'No connection. Your tasks are safe on this computer; try again when you are online.';

  @override
  String authServerError(String status) {
    return 'The server had a problem ($status). Try again in a moment.';
  }

  @override
  String get authServerMisconfigured =>
      'The server is not set up yet. Check the Worker address and its AUTH_SECRET.';

  @override
  String get authNotConfigured => 'Set the Worker address first, in Settings.';

  @override
  String authUnknownError(String detail) {
    return 'Something went wrong: $detail';
  }

  @override
  String get cloudSection => 'Cloud sync';

  @override
  String get workerUrlLabel => 'Worker address';

  @override
  String get workerUrlHint =>
      'https://todo-tasks-api.your-subdomain.workers.dev';

  @override
  String get workerUrlHelp =>
      'The address Cloudflare prints after the first deploy. Leave it empty to keep the app local only.';

  @override
  String get workerUrlInvalid => 'That address is not a web address.';

  @override
  String get workerUrlSaved => 'Worker address saved';

  @override
  String get saveWorkerUrl => 'Save';

  @override
  String get syncNow => 'Sync now';

  @override
  String get syncSignedOut => 'Not signed in';

  @override
  String get syncSynced => 'Synced';

  @override
  String get syncSyncing => 'Syncing';

  @override
  String get syncOffline => 'Offline';

  @override
  String get syncError => 'Sync failed';

  @override
  String get syncNever => 'Not synced yet';

  @override
  String syncLastAt(String date, String time) {
    return 'Last synced $date at $time';
  }

  @override
  String syncPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes waiting',
      one: '1 change waiting',
    );
    return '$_temp0';
  }

  @override
  String syncConflicts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks changed in two places; the newer copy was kept',
      one: '1 task changed in two places; the newer copy was kept',
    );
    return '$_temp0';
  }

  @override
  String syncRejected(String reason) {
    return 'The server refused some tasks: $reason';
  }

  @override
  String get syncStorageUnavailable =>
      'This computer has no secure storage, so the sign-in will not be remembered after you close the app.';

  @override
  String syncFailedBecause(String reason) {
    return 'Sync failed: $reason';
  }

  @override
  String get bootStarting => 'Starting…';

  @override
  String get bootFailedTitle => 'The app could not finish starting';

  @override
  String bootFailedStep(String step) {
    return 'It stopped at: $step';
  }

  @override
  String get bootRetry => 'Try again';

  @override
  String get bootStepFolder => 'finding the app\'s folder';

  @override
  String get bootStepSettings => 'reading the settings';

  @override
  String get bootStepSignIn => 'reading the saved sign-in';

  @override
  String get bootStepTasks => 'reading the tasks';

  @override
  String get bootStepArchive => 'the automatic archive';

  @override
  String get bootStepUnknown => 'starting up';

  @override
  String get bootStepContainer => 'preparing the app\'s services';

  @override
  String get bootFailedKindThrew => 'It threw an error';

  @override
  String get bootFailedKindTimedOut => 'It ran out of time';

  @override
  String bootFailedDetailsAt(String path) {
    return 'The full details are in $path';
  }

  @override
  String get bootFailedDetailsMissing => 'The full details could not be saved.';

  @override
  String get remindMe => 'Remind me';

  @override
  String get reminderNone => 'No reminder';

  @override
  String get reminderAt => 'Reminder';

  @override
  String get reminderPickDate => 'Pick the reminder\'s day';

  @override
  String get reminderPickTime => 'Pick the reminder\'s time';

  @override
  String get reminderUnsupported =>
      'Reminders arrive on Android in this version. The time is saved and shown here.';

  @override
  String get reminderBlocked =>
      'Notifications are off for Todo Tasks. The reminder is saved, but it will not appear on this device until you allow notifications.';

  @override
  String get reminderInexact =>
      'Android is not allowing exact alarms, so this reminder may arrive late.';

  @override
  String get repeat => 'Repeat';

  @override
  String get repeatNone => 'Does not repeat';

  @override
  String get repeatDaily => 'Daily';

  @override
  String get repeatWeekly => 'Weekly';

  @override
  String get repeatMonthly => 'Monthly';

  @override
  String get repeatNeedsDay =>
      'Set a scheduled day first: the repeat counts from it.';
}
