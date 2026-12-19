part of 'app_shell.dart';

/// Opening the task a reminder pointed at.
///
/// A tap on a reminder asks to see one task, so the shell clears any search
/// that would hide it, switches to the view it lives in and selects it. A
/// reminder for a task that has since been deleted opens the app and nothing
/// else: an id that no longer exists is not an error to report.
extension _ReminderOpen on _AppShellState {
  void wireReminders() {
    if (_remindersWired) return;
    _remindersWired = true;
    final reminders = AppScope.of(context).reminders;
    if (reminders == null) return;
    _reminderOpens = reminders.openRequests.listen(openFromReminder);
    unawaited(
      reminders.takeLaunchTaskId().then((id) {
        if (id != null && mounted) openFromReminder(id);
      }),
    );
  }

  void openFromReminder(String taskId) {
    final task = _repo.byId(taskId);
    if (task == null) return;
    if (_searching) {
      _cubit.clearSearch();
      _searchController.clear();
    }
    _view = TaskQueries.viewFor(task, _repo.today);
    _selectedId = task.id;
  }
}
