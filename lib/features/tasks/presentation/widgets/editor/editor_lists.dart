import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/theme/tokens/app_colors.dart';
import 'package:todo_tasks/theme/tokens/app_radius.dart';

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
                      borderRadius: AppRadius.pillRadius,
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
