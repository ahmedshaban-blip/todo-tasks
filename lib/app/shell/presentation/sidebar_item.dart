import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/shared/widgets/feedback/count_badge.dart';
import 'package:todo_tasks/app/shell/presentation/cubit/sidebar_item_cubit.dart';
import 'package:todo_tasks/theme/extensions/app_theme_extension.dart';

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
  late final SidebarItemCubit _hoveringCubit = SidebarItemCubit();

  @override
  void dispose() {
    _hoveringCubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SidebarItemCubit>.value(
      value: _hoveringCubit,
      child: BlocBuilder<SidebarItemCubit, bool>(
        builder: (context, hovering) {
          final hovered = hovering;

          final colors = context.colors;
          final textTheme = Theme.of(context).textTheme;
          final selected = widget.selected;

          return Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(10, 1, 10, 1),
            child: Tooltip(
              message: '${widget.label} - ${widget.shortcut}',
              waitDuration: const Duration(milliseconds: 600),
              child: MouseRegion(
                onEnter: (_) => _hoveringCubit.enter(),
                onExit: (_) => _hoveringCubit.leave(),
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
                          : hovered
                          ? colors.hover
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          widget.icon,
                          size: 18,
                          color: selected
                              ? colors.accent
                              : colors.textSecondary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            widget.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodyMedium?.copyWith(
                              color: selected
                                  ? colors.textPrimary
                                  : colors.textSecondary,
                              fontWeight: selected
                                  ? FontWeight.w600
                                  : FontWeight.w400,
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
        },
      ),
    );
  }
}
