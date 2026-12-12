import 'package:todo_tasks/core/utils/arabic_text.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';

/// Finding a task by what was typed, across both alphabets.
class TaskSearch {
  /// Instant search across open, finished and archived tasks. Arabic is
  /// normalised on both sides so ة/ه, ى/ي, أ/ا and diacritics do not matter.
  static List<Task> run(List<Task> all, String query) {
    final needle = ArabicText.normalize(query);
    if (needle.isEmpty) return const <Task>[];
    final results = all.where((task) {
      if (ArabicText.matches(task.title, query)) return true;
      if (ArabicText.matches(task.notes, query)) return true;
      for (final tag in task.tags) {
        if (ArabicText.matches(tag, query)) return true;
      }
      return false;
    }).toList();
    results.sort((a, b) {
      final byTitle = a.title.length.compareTo(b.title.length);
      if (byTitle != 0) return byTitle;
      return a.title.compareTo(b.title);
    });
    return results;
  }
}
