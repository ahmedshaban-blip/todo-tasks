import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'localization/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Todo Tasks'**
  String get appName;

  /// No description provided for @appTagline.
  ///
  /// In en, this message translates to:
  /// **'Offline task manager'**
  String get appTagline;

  /// No description provided for @sidebarViews.
  ///
  /// In en, this message translates to:
  /// **'Views'**
  String get sidebarViews;

  /// No description provided for @navToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get navToday;

  /// No description provided for @navUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get navUpcoming;

  /// No description provided for @navCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get navCompleted;

  /// No description provided for @navOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get navOverdue;

  /// No description provided for @navArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get navArchived;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search tasks'**
  String get searchHint;

  /// No description provided for @searchResultsFor.
  ///
  /// In en, this message translates to:
  /// **'Results for “{query}”'**
  String searchResultsFor(String query);

  /// No description provided for @searchNoResults.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches that search.'**
  String get searchNoResults;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// No description provided for @addTask.
  ///
  /// In en, this message translates to:
  /// **'Add task'**
  String get addTask;

  /// No description provided for @quickAddHint.
  ///
  /// In en, this message translates to:
  /// **'Write a task, then press Enter'**
  String get quickAddHint;

  /// No description provided for @quickAddHelp.
  ///
  /// In en, this message translates to:
  /// **'Try “call the bank tomorrow #money !2”'**
  String get quickAddHelp;

  /// No description provided for @newTask.
  ///
  /// In en, this message translates to:
  /// **'New task'**
  String get newTask;

  /// No description provided for @editTask.
  ///
  /// In en, this message translates to:
  /// **'Edit task'**
  String get editTask;

  /// No description provided for @taskTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get taskTitle;

  /// No description provided for @taskNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get taskNotes;

  /// No description provided for @scheduledDay.
  ///
  /// In en, this message translates to:
  /// **'Scheduled day'**
  String get scheduledDay;

  /// No description provided for @dueDate.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get dueDate;

  /// No description provided for @priority.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get priority;

  /// No description provided for @status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status;

  /// No description provided for @tags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get tags;

  /// No description provided for @checklist.
  ///
  /// In en, this message translates to:
  /// **'Checklist'**
  String get checklist;

  /// No description provided for @addChecklistItem.
  ///
  /// In en, this message translates to:
  /// **'Add a step'**
  String get addChecklistItem;

  /// No description provided for @addTag.
  ///
  /// In en, this message translates to:
  /// **'Add a tag'**
  String get addTag;

  /// No description provided for @notesHint.
  ///
  /// In en, this message translates to:
  /// **'Anything worth remembering'**
  String get notesHint;

  /// No description provided for @titleHint.
  ///
  /// In en, this message translates to:
  /// **'What needs doing?'**
  String get titleHint;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @archive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get archive;

  /// No description provided for @unarchive.
  ///
  /// In en, this message translates to:
  /// **'Restore from archive'**
  String get unarchive;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @markDone.
  ///
  /// In en, this message translates to:
  /// **'Mark done'**
  String get markDone;

  /// No description provided for @markInProgress.
  ///
  /// In en, this message translates to:
  /// **'Mark in progress'**
  String get markInProgress;

  /// No description provided for @markCancelled.
  ///
  /// In en, this message translates to:
  /// **'Mark cancelled'**
  String get markCancelled;

  /// No description provided for @markNotStarted.
  ///
  /// In en, this message translates to:
  /// **'Mark not started'**
  String get markNotStarted;

  /// No description provided for @reopen.
  ///
  /// In en, this message translates to:
  /// **'Reopen'**
  String get reopen;

  /// No description provided for @moveToToday.
  ///
  /// In en, this message translates to:
  /// **'Move to today'**
  String get moveToToday;

  /// No description provided for @moveToTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Move to tomorrow'**
  String get moveToTomorrow;

  /// No description provided for @moreActions.
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get moreActions;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @pickDate.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get pickDate;

  /// No description provided for @clearDate.
  ///
  /// In en, this message translates to:
  /// **'Clear date'**
  String get clearDate;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @tomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get tomorrow;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @noDate.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get noDate;

  /// No description provided for @scheduledFor.
  ///
  /// In en, this message translates to:
  /// **'Scheduled {date}'**
  String scheduledFor(String date);

  /// No description provided for @dueOn.
  ///
  /// In en, this message translates to:
  /// **'Due {date}'**
  String dueOn(String date);

  /// No description provided for @completedOn.
  ///
  /// In en, this message translates to:
  /// **'Completed {date}'**
  String completedOn(String date);

  /// No description provided for @archivedOn.
  ///
  /// In en, this message translates to:
  /// **'Archived {date}'**
  String archivedOn(String date);

  /// No description provided for @overdueSince.
  ///
  /// In en, this message translates to:
  /// **'Overdue since {date}'**
  String overdueSince(String date);

  /// No description provided for @tasksCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No tasks} one{1 task} other{{count} tasks}}'**
  String tasksCount(int count);

  /// No description provided for @daysLate.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 day late} other{{count} days late}}'**
  String daysLate(int count);

  /// No description provided for @checklistProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} steps'**
  String checklistProgress(int done, int total);

  /// No description provided for @archivedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 task archived} other{{count} tasks archived}}'**
  String archivedCount(int count);

  /// No description provided for @emptyToday.
  ///
  /// In en, this message translates to:
  /// **'Nothing due today. Enjoy the quiet.'**
  String get emptyToday;

  /// No description provided for @emptyUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Nothing scheduled ahead.'**
  String get emptyUpcoming;

  /// No description provided for @emptyCompleted.
  ///
  /// In en, this message translates to:
  /// **'Nothing completed yet.'**
  String get emptyCompleted;

  /// No description provided for @emptyOverdue.
  ///
  /// In en, this message translates to:
  /// **'Nothing is late. Good.'**
  String get emptyOverdue;

  /// No description provided for @emptyArchived.
  ///
  /// In en, this message translates to:
  /// **'The archive is empty.'**
  String get emptyArchived;

  /// No description provided for @emptySearch.
  ///
  /// In en, this message translates to:
  /// **'No task matches what you typed.'**
  String get emptySearch;

  /// No description provided for @emptyFiltered.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet.'**
  String get emptyFiltered;

  /// No description provided for @moveAllOverdueToToday.
  ///
  /// In en, this message translates to:
  /// **'Move all overdue to today'**
  String get moveAllOverdueToToday;

  /// No description provided for @archiveAllCompleted.
  ///
  /// In en, this message translates to:
  /// **'Archive all completed'**
  String get archiveAllCompleted;

  /// No description provided for @confirmDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this task?'**
  String get confirmDeleteTitle;

  /// No description provided for @confirmDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'“{title}” will be removed. You can undo with Ctrl+Z.'**
  String confirmDeleteBody(String title);

  /// No description provided for @confirmArchiveAllTitle.
  ///
  /// In en, this message translates to:
  /// **'Archive {count} completed tasks?'**
  String confirmArchiveAllTitle(int count);

  /// No description provided for @confirmArchiveAllBody.
  ///
  /// In en, this message translates to:
  /// **'They move to Archived and leave the Completed list.'**
  String get confirmArchiveAllBody;

  /// No description provided for @taskAdded.
  ///
  /// In en, this message translates to:
  /// **'Task added'**
  String get taskAdded;

  /// No description provided for @taskDeleted.
  ///
  /// In en, this message translates to:
  /// **'Task deleted'**
  String get taskDeleted;

  /// No description provided for @taskArchived.
  ///
  /// In en, this message translates to:
  /// **'Task archived'**
  String get taskArchived;

  /// No description provided for @taskRestored.
  ///
  /// In en, this message translates to:
  /// **'Task restored'**
  String get taskRestored;

  /// No description provided for @undoDone.
  ///
  /// In en, this message translates to:
  /// **'Undone'**
  String get undoDone;

  /// No description provided for @movedToToday.
  ///
  /// In en, this message translates to:
  /// **'Moved to today'**
  String get movedToToday;

  /// No description provided for @movedToTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Moved to tomorrow'**
  String get movedToTomorrow;

  /// No description provided for @tasksMoved.
  ///
  /// In en, this message translates to:
  /// **'Tasks moved'**
  String get tasksMoved;

  /// No description provided for @nothingToUndo.
  ///
  /// In en, this message translates to:
  /// **'Nothing to undo'**
  String get nothingToUndo;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @autoArchive.
  ///
  /// In en, this message translates to:
  /// **'Auto-archive completed tasks'**
  String get autoArchive;

  /// No description provided for @autoArchiveHint.
  ///
  /// In en, this message translates to:
  /// **'Move completed tasks to the archive after {days} days'**
  String autoArchiveHint(int days);

  /// No description provided for @backups.
  ///
  /// In en, this message translates to:
  /// **'Backups'**
  String get backups;

  /// No description provided for @backupNow.
  ///
  /// In en, this message translates to:
  /// **'Back up now'**
  String get backupNow;

  /// No description provided for @backupCreated.
  ///
  /// In en, this message translates to:
  /// **'Backup created'**
  String get backupCreated;

  /// No description provided for @lastBackup.
  ///
  /// In en, this message translates to:
  /// **'Last backup: {date}'**
  String lastBackup(String date);

  /// No description provided for @restoreBackup.
  ///
  /// In en, this message translates to:
  /// **'Restore this backup'**
  String get restoreBackup;

  /// No description provided for @restoreDone.
  ///
  /// In en, this message translates to:
  /// **'Backup restored'**
  String get restoreDone;

  /// No description provided for @exportJson.
  ///
  /// In en, this message translates to:
  /// **'Export to JSON'**
  String get exportJson;

  /// No description provided for @importJson.
  ///
  /// In en, this message translates to:
  /// **'Import from JSON'**
  String get importJson;

  /// No description provided for @exportDone.
  ///
  /// In en, this message translates to:
  /// **'Saved to {path}'**
  String exportDone(String path);

  /// No description provided for @importDone.
  ///
  /// In en, this message translates to:
  /// **'Imported {count} tasks'**
  String importDone(int count);

  /// No description provided for @importFailed.
  ///
  /// In en, this message translates to:
  /// **'Import failed: {error}'**
  String importFailed(String error);

  /// No description provided for @importReplaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace everything?'**
  String get importReplaceTitle;

  /// No description provided for @importReplaceBody.
  ///
  /// In en, this message translates to:
  /// **'The file has {count} tasks. Replace the current list, or merge them in?'**
  String importReplaceBody(int count);

  /// No description provided for @importReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get importReplace;

  /// No description provided for @importMerge.
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get importMerge;

  /// No description provided for @dataFolder.
  ///
  /// In en, this message translates to:
  /// **'Data folder: {path}'**
  String dataFolder(String path);

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String version(String version);

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// No description provided for @commandPalette.
  ///
  /// In en, this message translates to:
  /// **'Command palette'**
  String get commandPalette;

  /// No description provided for @commandHint.
  ///
  /// In en, this message translates to:
  /// **'Type a command…'**
  String get commandHint;

  /// No description provided for @cmdNewTask.
  ///
  /// In en, this message translates to:
  /// **'New task'**
  String get cmdNewTask;

  /// No description provided for @cmdGoToday.
  ///
  /// In en, this message translates to:
  /// **'Go to Today'**
  String get cmdGoToday;

  /// No description provided for @cmdGoUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Go to Upcoming'**
  String get cmdGoUpcoming;

  /// No description provided for @cmdGoCompleted.
  ///
  /// In en, this message translates to:
  /// **'Go to Completed'**
  String get cmdGoCompleted;

  /// No description provided for @cmdGoOverdue.
  ///
  /// In en, this message translates to:
  /// **'Go to Overdue'**
  String get cmdGoOverdue;

  /// No description provided for @cmdGoArchived.
  ///
  /// In en, this message translates to:
  /// **'Go to Archived'**
  String get cmdGoArchived;

  /// No description provided for @cmdToggleTheme.
  ///
  /// In en, this message translates to:
  /// **'Toggle light and dark'**
  String get cmdToggleTheme;

  /// No description provided for @cmdSwitchLanguage.
  ///
  /// In en, this message translates to:
  /// **'Switch language'**
  String get cmdSwitchLanguage;

  /// No description provided for @cmdExport.
  ///
  /// In en, this message translates to:
  /// **'Export tasks to JSON'**
  String get cmdExport;

  /// No description provided for @cmdImport.
  ///
  /// In en, this message translates to:
  /// **'Import tasks from JSON'**
  String get cmdImport;

  /// No description provided for @cmdBackupNow.
  ///
  /// In en, this message translates to:
  /// **'Back up now'**
  String get cmdBackupNow;

  /// No description provided for @cmdSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get cmdSettings;

  /// No description provided for @cmdShortcuts.
  ///
  /// In en, this message translates to:
  /// **'Keyboard shortcuts'**
  String get cmdShortcuts;

  /// No description provided for @cmdArchiveAllCompleted.
  ///
  /// In en, this message translates to:
  /// **'Archive all completed'**
  String get cmdArchiveAllCompleted;

  /// No description provided for @cmdMoveOverdue.
  ///
  /// In en, this message translates to:
  /// **'Move all overdue to today'**
  String get cmdMoveOverdue;

  /// No description provided for @shortcutsTitle.
  ///
  /// In en, this message translates to:
  /// **'Keyboard shortcuts'**
  String get shortcutsTitle;

  /// No description provided for @shortcutNewTask.
  ///
  /// In en, this message translates to:
  /// **'New task'**
  String get shortcutNewTask;

  /// No description provided for @shortcutSearch.
  ///
  /// In en, this message translates to:
  /// **'Focus search'**
  String get shortcutSearch;

  /// No description provided for @shortcutPalette.
  ///
  /// In en, this message translates to:
  /// **'Command palette'**
  String get shortcutPalette;

  /// No description provided for @shortcutUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo last change'**
  String get shortcutUndo;

  /// No description provided for @shortcutViews.
  ///
  /// In en, this message translates to:
  /// **'Switch view (1–5)'**
  String get shortcutViews;

  /// No description provided for @shortcutToggleDone.
  ///
  /// In en, this message translates to:
  /// **'Toggle done on the selected task'**
  String get shortcutToggleDone;

  /// No description provided for @shortcutEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit the selected task'**
  String get shortcutEdit;

  /// No description provided for @shortcutDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete the selected task'**
  String get shortcutDelete;

  /// No description provided for @shortcutMoveSelection.
  ///
  /// In en, this message translates to:
  /// **'Move the selection'**
  String get shortcutMoveSelection;

  /// No description provided for @shortcutClose.
  ///
  /// In en, this message translates to:
  /// **'Close a dialog or clear search'**
  String get shortcutClose;

  /// No description provided for @shortcutSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get shortcutSettings;

  /// No description provided for @shortcutHelp.
  ///
  /// In en, this message translates to:
  /// **'Show this list'**
  String get shortcutHelp;

  /// No description provided for @statusNotStarted.
  ///
  /// In en, this message translates to:
  /// **'Not started'**
  String get statusNotStarted;

  /// No description provided for @statusInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get statusInProgress;

  /// No description provided for @statusDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get statusDone;

  /// No description provided for @statusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get statusCancelled;

  /// No description provided for @priorityNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get priorityNone;

  /// No description provided for @priorityLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get priorityLow;

  /// No description provided for @priorityMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get priorityMedium;

  /// No description provided for @priorityHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get priorityHigh;

  /// No description provided for @tooltipToggleDone.
  ///
  /// In en, this message translates to:
  /// **'Toggle done (Space)'**
  String get tooltipToggleDone;

  /// No description provided for @tooltipEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit (Enter)'**
  String get tooltipEdit;

  /// No description provided for @tooltipDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete (Del)'**
  String get tooltipDelete;

  /// No description provided for @titleRequired.
  ///
  /// In en, this message translates to:
  /// **'A task needs a title'**
  String get titleRequired;

  /// No description provided for @exportFailed.
  ///
  /// In en, this message translates to:
  /// **'Export failed: {error}'**
  String exportFailed(String error);

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @signInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to sync your tasks'**
  String get signInTitle;

  /// No description provided for @signInSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your tasks stay on this computer and also go to your account, so another computer can pick them up.'**
  String get signInSubtitle;

  /// No description provided for @registerTitle.
  ///
  /// In en, this message translates to:
  /// **'Create an account'**
  String get registerTitle;

  /// No description provided for @registerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'One account keeps your tasks together on every computer you sign in on.'**
  String get registerSubtitle;

  /// No description provided for @emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailLabel;

  /// No description provided for @emailHint.
  ///
  /// In en, this message translates to:
  /// **'you@example.com'**
  String get emailHint;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// No description provided for @passwordHint.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters'**
  String get passwordHint;

  /// No description provided for @passwordTooShort.
  ///
  /// In en, this message translates to:
  /// **'A password needs at least 8 characters.'**
  String get passwordTooShort;

  /// No description provided for @emailLooksWrong.
  ///
  /// In en, this message translates to:
  /// **'That email address does not look right.'**
  String get emailLooksWrong;

  /// No description provided for @signInAction.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInAction;

  /// No description provided for @registerAction.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get registerAction;

  /// No description provided for @switchToRegister.
  ///
  /// In en, this message translates to:
  /// **'No account yet? Create one'**
  String get switchToRegister;

  /// No description provided for @switchToSignIn.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Sign in'**
  String get switchToSignIn;

  /// No description provided for @continueOffline.
  ///
  /// In en, this message translates to:
  /// **'Use without an account'**
  String get continueOffline;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @signOutTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get signOutTitle;

  /// No description provided for @signOutBody.
  ///
  /// In en, this message translates to:
  /// **'This removes the tasks stored on this computer for {email}, and the saved sign-in. Your tasks stay in your account and come back when you sign in again.'**
  String signOutBody(String email);

  /// No description provided for @signOutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Sign out and remove the local copy'**
  String get signOutConfirm;

  /// No description provided for @signedOut.
  ///
  /// In en, this message translates to:
  /// **'Signed out. The tasks on this computer were removed.'**
  String get signedOut;

  /// No description provided for @signInSucceeded.
  ///
  /// In en, this message translates to:
  /// **'Signed in as {email}'**
  String signInSucceeded(String email);

  /// No description provided for @accountSignedInAs.
  ///
  /// In en, this message translates to:
  /// **'Signed in as {email}'**
  String accountSignedInAs(String email);

  /// No description provided for @authWrongCredentials.
  ///
  /// In en, this message translates to:
  /// **'That email or password is not right.'**
  String get authWrongCredentials;

  /// No description provided for @authEmailTaken.
  ///
  /// In en, this message translates to:
  /// **'An account with that email already exists. Sign in instead.'**
  String get authEmailTaken;

  /// No description provided for @authWeakPassword.
  ///
  /// In en, this message translates to:
  /// **'The server wants a password of at least 8 characters.'**
  String get authWeakPassword;

  /// No description provided for @authInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'The server did not accept that email address.'**
  String get authInvalidEmail;

  /// No description provided for @authSessionEnded.
  ///
  /// In en, this message translates to:
  /// **'Your session ended. Sign in again to keep syncing.'**
  String get authSessionEnded;

  /// No description provided for @authOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection. Your tasks are safe on this computer; try again when you are online.'**
  String get authOffline;

  /// No description provided for @authServerError.
  ///
  /// In en, this message translates to:
  /// **'The server had a problem ({status}). Try again in a moment.'**
  String authServerError(String status);

  /// No description provided for @authServerMisconfigured.
  ///
  /// In en, this message translates to:
  /// **'The server is not set up yet. Check the Worker address and its AUTH_SECRET.'**
  String get authServerMisconfigured;

  /// No description provided for @authNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Set the Worker address first, in Settings.'**
  String get authNotConfigured;

  /// No description provided for @authUnknownError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong: {detail}'**
  String authUnknownError(String detail);

  /// No description provided for @cloudSection.
  ///
  /// In en, this message translates to:
  /// **'Cloud sync'**
  String get cloudSection;

  /// No description provided for @workerUrlLabel.
  ///
  /// In en, this message translates to:
  /// **'Worker address'**
  String get workerUrlLabel;

  /// No description provided for @workerUrlHint.
  ///
  /// In en, this message translates to:
  /// **'https://todo-tasks-api.your-subdomain.workers.dev'**
  String get workerUrlHint;

  /// No description provided for @workerUrlHelp.
  ///
  /// In en, this message translates to:
  /// **'The address Cloudflare prints after the first deploy. Leave it empty to keep the app local only.'**
  String get workerUrlHelp;

  /// No description provided for @workerUrlInvalid.
  ///
  /// In en, this message translates to:
  /// **'That address is not a web address.'**
  String get workerUrlInvalid;

  /// No description provided for @workerUrlSaved.
  ///
  /// In en, this message translates to:
  /// **'Worker address saved'**
  String get workerUrlSaved;

  /// No description provided for @saveWorkerUrl.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveWorkerUrl;

  /// No description provided for @syncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get syncNow;

  /// No description provided for @syncSignedOut.
  ///
  /// In en, this message translates to:
  /// **'Not signed in'**
  String get syncSignedOut;

  /// No description provided for @syncSynced.
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get syncSynced;

  /// No description provided for @syncSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing'**
  String get syncSyncing;

  /// No description provided for @syncOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get syncOffline;

  /// No description provided for @syncError.
  ///
  /// In en, this message translates to:
  /// **'Sync failed'**
  String get syncError;

  /// No description provided for @syncNever.
  ///
  /// In en, this message translates to:
  /// **'Not synced yet'**
  String get syncNever;

  /// No description provided for @syncLastAt.
  ///
  /// In en, this message translates to:
  /// **'Last synced {date} at {time}'**
  String syncLastAt(String date, String time);

  /// No description provided for @syncPending.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change waiting} other{{count} changes waiting}}'**
  String syncPending(int count);

  /// No description provided for @syncConflicts.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 task changed in two places; the newer copy was kept} other{{count} tasks changed in two places; the newer copy was kept}}'**
  String syncConflicts(int count);

  /// No description provided for @syncRejected.
  ///
  /// In en, this message translates to:
  /// **'The server refused some tasks: {reason}'**
  String syncRejected(String reason);

  /// No description provided for @syncStorageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This computer has no secure storage, so the sign-in will not be remembered after you close the app.'**
  String get syncStorageUnavailable;

  /// No description provided for @syncFailedBecause.
  ///
  /// In en, this message translates to:
  /// **'Sync failed: {reason}'**
  String syncFailedBecause(String reason);

  /// No description provided for @bootStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting…'**
  String get bootStarting;

  /// No description provided for @bootFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'The app could not finish starting'**
  String get bootFailedTitle;

  /// No description provided for @bootFailedStep.
  ///
  /// In en, this message translates to:
  /// **'It stopped at: {step}'**
  String bootFailedStep(String step);

  /// No description provided for @bootRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get bootRetry;

  /// No description provided for @bootStepFolder.
  ///
  /// In en, this message translates to:
  /// **'finding the app\'s folder'**
  String get bootStepFolder;

  /// No description provided for @bootStepSettings.
  ///
  /// In en, this message translates to:
  /// **'reading the settings'**
  String get bootStepSettings;

  /// No description provided for @bootStepSignIn.
  ///
  /// In en, this message translates to:
  /// **'reading the saved sign-in'**
  String get bootStepSignIn;

  /// No description provided for @bootStepTasks.
  ///
  /// In en, this message translates to:
  /// **'reading the tasks'**
  String get bootStepTasks;

  /// No description provided for @bootStepArchive.
  ///
  /// In en, this message translates to:
  /// **'the automatic archive'**
  String get bootStepArchive;

  /// No description provided for @bootStepUnknown.
  ///
  /// In en, this message translates to:
  /// **'starting up'**
  String get bootStepUnknown;

  /// No description provided for @bootStepContainer.
  ///
  /// In en, this message translates to:
  /// **'preparing the app\'s services'**
  String get bootStepContainer;

  /// No description provided for @bootFailedKindThrew.
  ///
  /// In en, this message translates to:
  /// **'It threw an error'**
  String get bootFailedKindThrew;

  /// No description provided for @bootFailedKindTimedOut.
  ///
  /// In en, this message translates to:
  /// **'It ran out of time'**
  String get bootFailedKindTimedOut;

  /// No description provided for @bootFailedDetailsAt.
  ///
  /// In en, this message translates to:
  /// **'The full details are in {path}'**
  String bootFailedDetailsAt(String path);

  /// No description provided for @bootFailedDetailsMissing.
  ///
  /// In en, this message translates to:
  /// **'The full details could not be saved.'**
  String get bootFailedDetailsMissing;

  /// No description provided for @remindMe.
  ///
  /// In en, this message translates to:
  /// **'Remind me'**
  String get remindMe;

  /// No description provided for @reminderNone.
  ///
  /// In en, this message translates to:
  /// **'No reminder'**
  String get reminderNone;

  /// No description provided for @reminderAt.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get reminderAt;

  /// No description provided for @reminderPickDate.
  ///
  /// In en, this message translates to:
  /// **'Pick the reminder\'s day'**
  String get reminderPickDate;

  /// No description provided for @reminderPickTime.
  ///
  /// In en, this message translates to:
  /// **'Pick the reminder\'s time'**
  String get reminderPickTime;

  /// No description provided for @reminderUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Reminders arrive on Android in this version. The time is saved and shown here.'**
  String get reminderUnsupported;

  /// No description provided for @reminderBlocked.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off for Todo Tasks. The reminder is saved, but it will not appear on this device until you allow notifications.'**
  String get reminderBlocked;

  /// No description provided for @reminderInexact.
  ///
  /// In en, this message translates to:
  /// **'Android is not allowing exact alarms, so this reminder may arrive late.'**
  String get reminderInexact;

  /// No description provided for @repeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get repeat;

  /// No description provided for @repeatNone.
  ///
  /// In en, this message translates to:
  /// **'Does not repeat'**
  String get repeatNone;

  /// No description provided for @repeatDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get repeatDaily;

  /// No description provided for @repeatWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get repeatWeekly;

  /// No description provided for @repeatMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get repeatMonthly;

  /// No description provided for @repeatNeedsDay.
  ///
  /// In en, this message translates to:
  /// **'Set a scheduled day first: the repeat counts from it.'**
  String get repeatNeedsDay;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
