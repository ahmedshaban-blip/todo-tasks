import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/features/sync/domain/cloud_services.dart';
import 'package:todo_tasks/core/l10n/l10n.dart';
import 'package:todo_tasks/core/theme/app_colors.dart';
import 'package:todo_tasks/core/widgets/bidi_text.dart';
import 'package:todo_tasks/core/widgets/pills.dart';
import 'package:todo_tasks/features/sync/presentation/widgets/sync_status_chip.dart';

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

/// The account row at the foot of the sidebar: who is signed in, how the last
/// sync went, and the two actions that belong there.
class SidebarAccount extends StatelessWidget {
  const SidebarAccount({
    super.key,
    required this.cloud,
    required this.onSignIn,
    required this.onSignOut,
    required this.onSyncNow,
  });

  final CloudServices cloud;
  final VoidCallback onSignIn;
  final VoidCallback onSignOut;
  final VoidCallback onSyncNow;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[cloud.session, cloud.sync]),
      builder: (context, _) {
        final user = cloud.session.user;
        if (user == null) {
          return Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(14, 6, 14, 8),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onSignIn,
                icon: const Icon(Icons.cloud_outlined, size: 16),
                label: Text(
                  l10n.signIn,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          );
        }
        final status = cloud.sync.status;
        return Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 6, 10, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 2, end: 4),
                child: Row(
                  children: <Widget>[
                    Icon(
                      Icons.account_circle_outlined,
                      size: 14,
                      color: colors.textMuted,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: BidiText(
                        user.email,
                        maxLines: 1,
                        style: textTheme.labelSmall
                            ?.copyWith(color: colors.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: <Widget>[
                  Flexible(
                    child: SyncStatusChip(status: status, onTap: onSyncNow),
                  ),
                  const SizedBox(width: 4),
                  SidebarIconAction(
                    icon: Icons.sync,
                    tooltip: l10n.syncNow,
                    onPressed: status.isBusy ? null : onSyncNow,
                  ),
                  SidebarIconAction(
                    icon: Icons.logout_rounded,
                    tooltip: l10n.signOut,
                    onPressed: onSignOut,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
