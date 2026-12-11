import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/core/l10n/l10n.dart';
import 'package:todo_tasks/core/theme/app_colors.dart';
import 'package:todo_tasks/core/widgets/bidi_text.dart';

/// Tags as chips with an inline add field.
class TagEditor extends StatefulWidget {
  const TagEditor({super.key, required this.tags, required this.onChanged});

  final List<String> tags;
  final ValueChanged<List<String>> onChanged;

  @override
  State<TagEditor> createState() => _TagEditorState();
}

class _TagEditorState extends State<TagEditor> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _add(String raw) {
    final tag = raw.trim().replaceAll('#', '');
    if (tag.isEmpty) return;
    if (widget.tags.contains(tag)) {
      _controller.clear();
      return;
    }
    widget.onChanged(<String>[...widget.tags, tag]);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (widget.tags.isNotEmpty)
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: 8),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                for (final tag in widget.tags)
                  Container(
                    padding: const EdgeInsetsDirectional.fromSTEB(8, 3, 4, 3),
                    decoration: BoxDecoration(
                      color: colors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: colors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          '#$tag',
                          style: Theme.of(context)
                              .textTheme
                              .labelMedium
                              ?.copyWith(color: colors.textSecondary),
                        ),
                        const SizedBox(width: 2),
                        InkResponse(
                          radius: 12,
                          onTap: () => widget.onChanged(<String>[
                            for (final entry in widget.tags)
                              if (entry != tag) entry,
                          ]),
                          child: Icon(
                            Icons.close_rounded,
                            size: 13,
                            color: colors.textMuted,
                          ),
                        ),
                      ],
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
            hintText: l10n.addTag,
            isDense: true,
            prefixIcon: Icon(Icons.tag, size: 16, color: colors.textMuted),
          ),
        ),
      ],
    );
  }
}

/// Checklist steps: tick them, delete them, add new ones.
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
