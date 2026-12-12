import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/theme/extensions/app_theme_extension.dart';

class SidebarIconAction extends StatelessWidget {
  const SidebarIconAction({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;

  /// Null disables the button, which is how a sync in flight says it is busy.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Tooltip(
      message: tooltip,
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
        color: colors.textSecondary,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints.tightFor(width: 32, height: 32),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}
