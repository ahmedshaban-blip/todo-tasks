import 'package:material_ui/material_ui.dart';
import 'package:todo_tasks/theme/tokens/app_radius.dart';


/// A small label with an icon, used for dates, statuses and counts on a row.
class Pill extends StatelessWidget {
  const Pill({
    super.key,
    required this.label,
    required this.foreground,
    required this.background,
    this.icon,
    this.dense = false,
  });

  final String label;
  final Color foreground;
  final Color background;
  final IconData? icon;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: EdgeInsetsDirectional.only(
        start: dense ? 6 : 7,
        end: dense ? 7 : 8,
        top: dense ? 2 : 3,
        bottom: dense ? 2 : 3,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadius.pillRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: dense ? 11 : 12.5, color: foreground),
            const SizedBox(width: 4),
          ],
          // A pill has to give way on a phone: it sits in a wrap beside the
          // status ring and the row menu, which leaves little room.
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: (dense ? textTheme.labelSmall : textTheme.labelMedium)
                  ?.copyWith(color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}

/// Priority as a small flag: high reads as urgent, low stays quiet.
