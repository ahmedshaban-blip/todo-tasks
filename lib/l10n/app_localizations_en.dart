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
}
