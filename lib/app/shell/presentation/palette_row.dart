import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/shared/widgets/inputs/bidi_text.dart';
import 'package:todo_tasks/shared/widgets/inputs/key_cap.dart';
import 'package:todo_tasks/app/shell/presentation/palette_command.dart';
import 'package:todo_tasks/theme/tokens/app_radius.dart';
import 'package:todo_tasks/theme/extensions/app_theme_extension.dart';

/// One line of the palette.
class PaletteRow extends StatelessWidget {
  const PaletteRow({
    super.key,
    required this.command,
    required this.selected,
    required this.onTap,
    required this.onHover,
  });

  final PaletteCommand command;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onHover;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MouseRegion(
      onEnter: (_) => onHover(),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          margin: const EdgeInsetsDirectional.fromSTEB(10, 1, 10, 1),
          padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 12, 10),
          decoration: BoxDecoration(
            color: selected ? colors.selected : Colors.transparent,
            borderRadius: AppRadius.smallRadius,
          ),
          child: Row(
            children: <Widget>[
              Icon(command.icon, size: 17, color: colors.textSecondary),
              const SizedBox(width: 10),
              Expanded(
                child: BidiText(
                  command.label,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: selected ? colors.textPrimary : colors.textSecondary,
                  ),
                ),
              ),
              if (command.shortcut != null) KeyCap(label: command.shortcut!),
            ],
          ),
        ),
      ),
    );
  }
}
