import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/shared/widgets/inputs/bidi_text.dart';
import 'package:todo_tasks/theme/extensions/app_theme_extension.dart';
import 'package:todo_tasks/theme/tokens/app_radius.dart';

/// Checklist steps: progress bar, tick them, delete them, add new ones fast.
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
  final FocusNode _focusNode = FocusNode(debugLabel: 'checklist-add');

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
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
    _focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final total = widget.items.length;
    final done = widget.items.where((item) => item.done).length;
    final progress = total == 0 ? 0.0 : done / total;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (total > 0) ...<Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: ClipRRect(
                  borderRadius: AppRadius.pillRadius,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: progress),
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOut,
                    builder: (context, value, _) => LinearProgressIndicator(
                      value: value,
                      minHeight: 5,
                      backgroundColor: colors.border,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        done == total ? colors.success : colors.primary,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                l10n.checklistProgress(done, total),
                style: textTheme.labelSmall?.copyWith(
                  color: done == total ? colors.success : colors.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
        for (final item in widget.items)
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: 4),
            child: Container(
              padding: const EdgeInsetsDirectional.fromSTEB(2, 2, 6, 2),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: AppRadius.smallRadius,
                border: Border.all(color: colors.border),
              ),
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
                  const SizedBox(width: 4),
                  Expanded(
                    child: BidiText(
                      item.text,
                      softWrap: true,
                      style: textTheme.bodyMedium?.copyWith(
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
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints.tightFor(
                      width: 28,
                      height: 28,
                    ),
                    padding: EdgeInsets.zero,
                    onPressed: () => widget.onChanged(<ChecklistItem>[
                      for (final entry in widget.items)
                        if (entry.id != item.id) entry,
                    ]),
                    icon: Icon(
                      Icons.close_rounded,
                      size: 14,
                      color: colors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (total > 0) const SizedBox(height: 4),
        TextField(
          controller: _controller,
          focusNode: _focusNode,
          onSubmitted: _add,
          textInputAction: TextInputAction.done,
          style: textTheme.bodyMedium,
          decoration: InputDecoration(
            hintText: l10n.addChecklistItem,
            isDense: true,
            prefixIcon: Icon(
              Icons.playlist_add_rounded,
              size: 17,
              color: colors.textMuted,
            ),
            suffixIcon: IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: l10n.addChecklistItem,
              onPressed: () => _add(_controller.text),
              icon: Icon(Icons.add_rounded, size: 17, color: colors.accent),
            ),
          ),
        ),
      ],
    );
  }
}
