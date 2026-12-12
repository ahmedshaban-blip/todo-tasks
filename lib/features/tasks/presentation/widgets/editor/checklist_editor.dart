import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/theme/tokens/app_colors.dart';
import 'package:todo_tasks/shared/widgets/inputs/bidi_text.dart';

/// Tags as chips with an inline add field.

class ChecklistEditor extends StatefulWidget {
  const ChecklistEditor({
    super.key,
    required this.items,
    required this.onChanged,
  });

  final List<ChecklistItem> items;
  final ValueChanged<List<ChecklistItem>> onChanged;

  @override
  State<ChecklistEditor> createState() => _ChecklistEditorState();
}

class _ChecklistEditorState extends State<ChecklistEditor> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _add(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return;
    final id = 'c${DateTime.now().microsecondsSinceEpoch}';
    widget.onChanged(<ChecklistItem>[
      ...widget.items,
      ChecklistItem(id: id, text: text),
    ]);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (final item in widget.items)
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: 2),
            child: Row(
              children: <Widget>[
                Checkbox(
                  value: item.done,
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  onChanged: (value) => widget.onChanged(<ChecklistItem>[
                    for (final entry in widget.items)
                      entry.id == item.id
                          ? entry.copyWith(done: value ?? false)
                          : entry,
                  ]),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: BidiText(
                    item.text,
                    softWrap: true,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: item.done
                              ? colors.textMuted
                              : colors.textPrimary,
                          decoration: item.done
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                          decorationColor: colors.textMuted,
                        ),
                  ),
                ),
                InkResponse(
                  radius: 14,
                  onTap: () => widget.onChanged(<ChecklistItem>[
                    for (final entry in widget.items)
                      if (entry.id != item.id) entry,
                  ]),
                  child: Icon(
                    Icons.close_rounded,
                    size: 14,
                    color: colors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        TextField(
          controller: _controller,
          onSubmitted: _add,
          style: Theme.of(context).textTheme.bodyMedium,
          decoration: InputDecoration(
            hintText: l10n.addChecklistItem,
            isDense: true,
            prefixIcon: Icon(
              Icons.playlist_add_rounded,
              size: 17,
              color: colors.textMuted,
            ),
          ),
        ),
      ],
    );
  }
}
