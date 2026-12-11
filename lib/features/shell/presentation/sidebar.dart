import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/features/sync/domain/cloud_services.dart';
import 'package:todo_tasks/core/app_info.dart';
import 'package:todo_tasks/features/tasks/domain/task_queries.dart';
import 'package:todo_tasks/core/l10n/l10n.dart';
import 'package:todo_tasks/core/theme/app_colors.dart';
import 'package:todo_tasks/features/tasks/presentation/date_labels.dart';
import 'package:todo_tasks/core/widgets/bidi_text.dart';
import 'package:todo_tasks/features/shell/presentation/sidebar_parts.dart';

/// The desktop sidebar: the five views with live counts, the add button, and the
/// language and theme switches. It mirrors to the right edge in Arabic because
/// it is the first child of a row inside a right-to-left Directionality.
class Sidebar extends StatelessWidget {
  const Sidebar({
    super.key,
    required this.view,
    required this.counts,
    required this.onSelectView,
    required this.onAddTask,
    required this.onOpenSettings,
    required this.onOpenPalette,
    required this.onToggleTheme,
    required this.onChangeLanguage,
    required this.locale,
    required this.isDark,
    this.cloud,
    this.onSignIn,
    this.onSignOut,
    this.onSyncNow,
  });

  final TaskView view;
  final ViewCounts counts;
  final ValueChanged<TaskView> onSelectView;
  final VoidCallback onAddTask;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenPalette;
  final VoidCallback onToggleTheme;
  final ValueChanged<Locale?> onChangeLanguage;
  final Locale? locale;
  final bool isDark;

  /// Null when the build has no cloud at all: the row is simply absent and
  /// every task feature keeps working.
  final CloudServices? cloud;
  final VoidCallback? onSignIn;
  final VoidCallback? onSignOut;
  final VoidCallback? onSyncNow;

  static const Map<TaskView, IconData> _icons = <TaskView, IconData>{
    TaskView.today: Icons.wb_sunny_outlined,
    TaskView.upcoming: Icons.calendar_month_outlined,
    TaskView.completed: Icons.check_circle_outline,
    TaskView.overdue: Icons.error_outline_rounded,
    TaskView.archived: Icons.inventory_2_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: 252,
      color: colors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(18, 20, 18, 16),
            child: Row(
              children: <Widget>[
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset(
                    'assets/icon/app_icon.png',
                    width: 30,
                    height: 30,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        AppInfo.name,
                        style: textTheme.titleMedium
                            ?.copyWith(color: colors.textPrimary),
                      ),
                      BidiText(
                        l10n.appTagline,
                        maxLines: 1,
                        style: textTheme.labelSmall
                            ?.copyWith(color: colors.textMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(14, 0, 14, 6),
            child: SidebarAddButton(onPressed: onAddTask),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 16, 20, 6),
            child: Text(
              l10n.sidebarViews.toUpperCase(),
              style: textTheme.labelSmall?.copyWith(
                color: colors.textMuted,
                letterSpacing: 0.8,
              ),
            ),
          ),
          // The five views scroll, everything else stays put. A phone held
          // sideways is 412 pixels tall and the sidebar's fixed rows alone are
          // more than that, so without this the column overflows by a few
          // dozen pixels and the drawer cuts the last view in half.
          Expanded(
            child: SingleChildScrollView(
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
            ),
          ),
          if (cloud != null && onSignIn != null && onSignOut != null && onSyncNow != null)
            SidebarAccount(
              cloud: cloud!,
              onSignIn: onSignIn!,
              onSignOut: onSignOut!,
              onSyncNow: onSyncNow!,
            ),
          Divider(color: colors.border, height: 1),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(10, 8, 10, 2),
            child: Row(
              children: <Widget>[
                Flexible(
                  child: LanguageButton(
                    locale: locale,
                    onChange: onChangeLanguage,
                  ),
                ),
                const SizedBox(width: 4),
                const Spacer(),
                SidebarIconAction(
                  icon: isDark
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                  tooltip: isDark ? l10n.themeLight : l10n.themeDark,
                  onPressed: onToggleTheme,
                ),
                SidebarIconAction(
                  icon: Icons.keyboard_command_key_outlined,
                  tooltip: '${l10n.commandPalette} - Ctrl+K',
                  onPressed: onOpenPalette,
                ),
                SidebarIconAction(
                  icon: Icons.settings_outlined,
                  tooltip: '${l10n.settings} - Ctrl+,',
                  onPressed: onOpenSettings,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 12),
            child: Text(
              l10n.version(AppInfo.version),
              style: textTheme.labelSmall?.copyWith(color: colors.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}
