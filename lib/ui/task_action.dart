/// Everything the row menu, the command palette and the keyboard can ask a task
/// to do. The shell owns the behaviour, so the row stays presentational.
enum TaskAction {
  edit,
  startProgress,
  markDone,
  markCancelled,
  markNotStarted,
  moveToToday,
  moveToTomorrow,
  pickDate,
  archive,
  unarchive,
  delete,
}
