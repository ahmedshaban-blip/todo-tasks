import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/l10n/l10n.dart';
import 'package:todo_tasks/core/theme/app_colors.dart';

class SidebarAddButton extends StatefulWidget {
  const SidebarAddButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  State<SidebarAddButton> createState() => _SidebarAddButtonState();
}

class _SidebarAddButtonState extends State<SidebarAddButton> {
  bool _hovering = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    // The fill comes from the palette's own primary pair, so the label keeps
    // its contrast on hover and while pressed. No overlay is painted on top:
    // an overlay is what made the label unreadable before.
    final Color fill;
    if (_pressed) {
      fill = Color.alphaBlend(colors.pressedOverlay, colors.primaryHover);
    } else if (_hovering) {
      fill = colors.primaryHover;
    } else {
      fill = colors.primary;
    }

    return Tooltip(
      message: '${l10n.newTask} - Ctrl+N',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovering = true),
        onExit: (_) => setState(() => _hovering = false),
        child: Material(
          color: fill,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: widget.onPressed,
            onHighlightChanged: (value) => setState(() => _pressed = value),
            hoverColor: Colors.transparent,
            highlightColor: Colors.transparent,
            splashColor: Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: Row(
                children: <Widget>[
                  Icon(Icons.add_rounded, size: 18, color: colors.onPrimary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.addTask,
                      style: Theme.of(context)
                          .textTheme
                          .labelLarge
                          ?.copyWith(color: colors.onPrimary),
                    ),
                  ),
                  Text(
                    'Ctrl+N',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: colors.onPrimary.withValues(alpha: 0.75),
                        ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
