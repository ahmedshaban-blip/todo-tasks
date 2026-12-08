import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../theme/app_colors.dart';
import '../widgets/pills.dart';

class SidebarAddButton extends StatelessWidget {
  const SidebarAddButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    return Tooltip(
      message: '${l10n.newTask} - Ctrl+N',
      child: Material(
        color: colors.primary,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onPressed,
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
                        color: colors.onPrimary.withValues(alpha: 0.6),
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SidebarItem extends StatefulWidget {
  const SidebarItem({
    super.key,
    required this.icon,
    required this.label,
    required this.count,
    required this.selected,
    required this.shortcut,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final int count;
  final bool selected;
  final String shortcut;
  final VoidCallback onTap;

  @override
  State<SidebarItem> createState() => _SidebarItemState();
}

class _SidebarItemState extends State<SidebarItem> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final selected = widget.selected;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(10, 1, 10, 1),
      child: Tooltip(
        message: '${widget.label} - ${widget.shortcut}',
        waitDuration: const Duration(milliseconds: 600),
        child: MouseRegion(
          onEnter: (_) => setState(() => _hovering = true),
          onExit: (_) => setState(() => _hovering = false),
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: widget.onTap,
            behavior: HitTestBehavior.opaque,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              height: 38,
              padding: const EdgeInsetsDirectional.fromSTEB(10, 0, 10, 0),
              decoration: BoxDecoration(
                color: selected
                    ? colors.selected
                    : _hovering
                        ? colors.hover
                        : Colors.transparent,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    widget.icon,
                    size: 18,
                    color: selected ? colors.accent : colors.textSecondary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium?.copyWith(
                        color: selected ? colors.textPrimary : colors.textSecondary,
                        fontWeight:
                            selected ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ),
                  CountBadge(count: widget.count, selected: selected),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SidebarIconAction extends StatelessWidget {
  const SidebarIconAction({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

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

class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key, required this.locale, required this.onChange});

  final Locale? locale;
  final ValueChanged<Locale?> onChange;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final label = switch (locale?.languageCode) {
      'ar' => 'العربية',
      'en' => 'English',
      _ => l10n.themeSystem,
    };

    return PopupMenuButton<Locale?>(
      tooltip: l10n.language,
      onSelected: onChange,
      itemBuilder: (context) => <PopupMenuEntry<Locale?>>[
        PopupMenuItem<Locale?>(
          value: null,
          child: Text(l10n.themeSystem),
        ),
        const PopupMenuItem<Locale?>(
          value: Locale('en'),
          child: Text('English'),
        ),
        const PopupMenuItem<Locale?>(
          value: Locale('ar'),
          child: Text('العربية'),
        ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: colors.background,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: colors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.language, size: 15, color: colors.textSecondary),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(color: colors.textSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
