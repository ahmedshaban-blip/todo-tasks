part of 'app_shell.dart';

/// The bar above the list: the view's name, the search field and whatever
/// action the view offers.
class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.subtitle,
    required this.searchController,
    required this.searchFocus,
    required this.onSearchChanged,
    required this.onClearSearch,
    this.trailing,
    this.syncChip,
    this.compact = false,
    this.onOpenMenu,
  });

  final String title;
  final String subtitle;
  final TextEditingController searchController;
  final FocusNode searchFocus;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final Widget? trailing;

  /// The compact header's sync indicator, beside the search field.
  final Widget? syncChip;

  /// Phone width: the title row keeps the menu button and the search field
  /// takes the line below it, instead of both competing for 390 pixels.
  final bool compact;
  final VoidCallback? onOpenMenu;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;

    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        BidiText(title, maxLines: 1, style: textTheme.headlineSmall),
        const SizedBox(height: 2),
        Text(
          subtitle,
          style: textTheme.bodySmall?.copyWith(color: colors.textMuted),
        ),
      ],
    );

    final search = TextField(
      controller: searchController,
      focusNode: searchFocus,
      onChanged: onSearchChanged,
      style: textTheme.bodyMedium,
      decoration: InputDecoration(
        hintText: l10n.searchHint,
        prefixIcon: Icon(Icons.search, size: 17, color: colors.textMuted),
        suffixIcon: searchController.text.isEmpty
            ? (compact
                  ? null
                  : Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: Align(
                        alignment: AlignmentDirectional.centerEnd,
                        widthFactor: 1,
                        child: KeyCap(label: 'Ctrl+F'),
                      ),
                    ))
            : IconButton(
                onPressed: onClearSearch,
                icon: const Icon(Icons.close_rounded, size: 16),
                color: colors.textMuted,
                tooltip: l10n.clearSearch,
              ),
      ),
    );

    if (compact) {
      return Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(8, 6, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                if (onOpenMenu != null)
                  IconButton(
                    onPressed: onOpenMenu,
                    icon: const Icon(Icons.menu_rounded, size: 22),
                    color: colors.textSecondary,
                    tooltip: l10n.sidebarViews,
                    constraints: const BoxConstraints.tightFor(
                      width: 44,
                      height: 44,
                    ),
                  ),
                Expanded(child: titleBlock),
                if (trailing != null) ...<Widget>[
                  const SizedBox(width: 8),
                  trailing!,
                ],
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: <Widget>[
                Expanded(child: search),
                if (syncChip != null) ...<Widget>[
                  const SizedBox(width: 6),
                  syncChip!,
                ],
              ],
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(22, 18, 22, 10),
      child: Row(
        children: <Widget>[
          Expanded(child: titleBlock),
          if (trailing != null) ...<Widget>[
            trailing!,
            const SizedBox(width: 12),
          ],
          SizedBox(width: 280, child: search),
        ],
      ),
    );
  }
}
