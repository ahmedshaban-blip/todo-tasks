import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/shared/widgets/inputs/bidi_text.dart';
import 'package:todo_tasks/features/tasks/presentation/cubit/day_header_cubit.dart';
import 'package:todo_tasks/theme/tokens/app_radius.dart';
import 'package:todo_tasks/theme/extensions/app_theme_extension.dart';

/// A day heading in Upcoming, Completed and Archived. It doubles as the drop
/// target for dragging a task onto another day.
class DayHeader extends StatefulWidget {
  const DayHeader({
    super.key,
    required this.label,
    required this.count,
    this.onAcceptDrop,
    this.showDropHint = false,
  });

  final String label;
  final int count;
  final void Function(String taskId)? onAcceptDrop;
  final bool showDropHint;

  @override
  State<DayHeader> createState() => _DayHeaderState();
}

class _DayHeaderState extends State<DayHeader> {
  late final DayHeaderCubit _hoveringCubit = DayHeaderCubit();

  @override
  void dispose() {
    _hoveringCubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<DayHeaderCubit>.value(
      value: _hoveringCubit,
      child: BlocBuilder<DayHeaderCubit, bool>(
        builder: (context, hovering) {
          final hovered = hovering;

          final colors = context.colors;
          final textTheme = Theme.of(context).textTheme;

          final content = AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            margin: const EdgeInsetsDirectional.only(top: 14, bottom: 8),
            padding: const EdgeInsetsDirectional.fromSTEB(10, 6, 10, 6),
            decoration: BoxDecoration(
              color: hovered ? colors.infoSubtle : Colors.transparent,
              borderRadius: AppRadius.smallRadius,
              border: Border.all(
                color: hovered ? colors.info : Colors.transparent,
              ),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: BidiText(
                    widget.label,
                    style: textTheme.labelLarge?.copyWith(
                      color: hovered ? colors.info : colors.textSecondary,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${widget.count}',
                  style: textTheme.labelMedium?.copyWith(
                    color: colors.textMuted,
                  ),
                ),
                if (widget.showDropHint && hovered) ...<Widget>[
                  const SizedBox(width: 8),
                  Icon(
                    Icons.move_to_inbox_outlined,
                    size: 15,
                    color: colors.info,
                  ),
                ],
              ],
            ),
          );

          final handler = widget.onAcceptDrop;
          if (handler == null) return content;

          return DragTarget<String>(
            onWillAcceptWithDetails: (_) {
              _hoveringCubit.enter();
              return true;
            },
            onLeave: (_) => _hoveringCubit.leave(),
            onAcceptWithDetails: (details) {
              _hoveringCubit.leave();
              handler(details.data);
            },
            builder: (context, candidate, rejected) => content,
          );
        },
      ),
    );
  }
}
