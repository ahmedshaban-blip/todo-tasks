part of 'app_shell.dart';

/// The count at the foot of a desktop window.
class _StatusBar extends StatelessWidget {
  const _StatusBar({required this.taskCount});

  final int taskCount;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;

    Widget hint(String key, String label) => Padding(
          padding: const EdgeInsetsDirectional.only(start: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              KeyCap(label: key),
              const SizedBox(width: 5),
              Text(
                label,
                style: textTheme.labelSmall?.copyWith(color: colors.textMuted),
              ),
            ],
          ),
        );

    return Container(
      height: 36,
      padding: const EdgeInsetsDirectional.fromSTEB(22, 0, 22, 0),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.border)),
      ),
      // The keyboard hints are a desktop extra, and the first thing to go when
      // a narrow window cannot hold them beside the count.
      child: LayoutBuilder(
        builder: (context, constraints) {
          final roomy = constraints.maxWidth >= 620;
          final some = constraints.maxWidth >= 420;
          return Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  l10n.tasksCount(taskCount),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall?.copyWith(color: colors.textMuted),
                ),
              ),
              if (roomy) ...<Widget>[
                hint('Space', l10n.markDone),
                hint('Enter', l10n.edit),
              ],
              if (some) hint('Ctrl+K', l10n.commandPalette),
            ],
          );
        },
      ),
    );
  }
}
