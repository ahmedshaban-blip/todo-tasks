import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/features/tasks/presentation/date_labels.dart';
import 'package:todo_tasks/features/tasks/domain/task_view.dart';
import 'package:todo_tasks/features/shell/presentation/sidebar_parts.dart';

/// The five views, in the order the shortcuts number them.
class SidebarViewList extends StatelessWidget {
  const SidebarViewList({
    super.key,
    required this.view,
    required this.counts,
    required this.onSelectView,
  });

  final TaskView view;
  final ViewCounts counts;
  final ValueChanged<TaskView> onSelectView;

  static const Map<TaskView, IconData> _icons = <TaskView, IconData>{
    TaskView.today: Icons.today_outlined,
    TaskView.upcoming: Icons.date_range_outlined,
    TaskView.completed: Icons.check_circle_outline,
    TaskView.overdue: Icons.error_outline_rounded,
    TaskView.archived: Icons.inventory_2_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (final entry in _icons.entries)
            SidebarItem(
              icon: entry.value,
              label: DateLabels.view(entry.key, l10n),
              count: counts.of(entry.key),
              selected: entry.key == view,
              shortcut: 'Ctrl+${entry.key.index + 1}',
              onTap: () => onSelectView(entry.key),
            ),
        ],
      ),
    );
  }
}
