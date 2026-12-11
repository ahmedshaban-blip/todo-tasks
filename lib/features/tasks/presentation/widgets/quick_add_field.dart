import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/features/tasks/domain/quick_add_parser.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/core/l10n/l10n.dart';
import 'package:todo_tasks/core/theme/app_colors.dart';
import 'package:todo_tasks/features/tasks/presentation/date_labels.dart';
import 'package:todo_tasks/core/widgets/pills.dart';
import 'package:todo_tasks/core/widgets/priority_flag.dart';
import 'package:todo_tasks/features/tasks/presentation/cubit/quick_add_preview_cubit.dart';

/// The one-line add field. It reads the date, priority and tags as you type and
/// shows what it understood, so the guess is visible before it is saved.
class QuickAddField extends StatefulWidget {
  const QuickAddField({
    super.key,
    required this.today,
    required this.onSubmit,
    this.focusNode,
  });

  final DateTime today;
  final void Function(QuickAddResult result) onSubmit;
  final FocusNode? focusNode;

  @override
  State<QuickAddField> createState() => _QuickAddFieldState();
}

class _QuickAddFieldState extends State<QuickAddField> {
  late final QuickAddPreviewCubit _cubit = QuickAddPreviewCubit();
  static const QuickAddParser _parser = QuickAddParser();

  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _cubit.close();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    if (value.trim().isEmpty) {
      _cubit.clear();
      return;
    }
    _cubit.show(_parser.parse(value, now: widget.today));
  }

  void _submit() {
    final text = _controller.text;
    if (text.trim().isEmpty) return;
    final result = _parser.parse(text, now: widget.today);
    if (result.title.trim().isEmpty) return;
    widget.onSubmit(result);
    _controller.clear();
    _cubit.clear();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<QuickAddPreviewCubit>.value(
      value: _cubit,
      child: BlocBuilder<QuickAddPreviewCubit, QuickAddResult?>(
      builder: (context, preview) {

    final colors = context.colors;
    final l10n = context.l10n;
    final arabic = context.isArabicInterface;
    // preview comes from the cubit through the builder below.
    final pills = <Widget>[
      if (preview != null && preview.scheduledDate != null)
        Pill(
          label: l10n.scheduledFor(
            DateLabels.day(preview.scheduledDate!, widget.today, l10n,
                arabic: arabic),
          ),
          icon: Icons.event_outlined,
          foreground: colors.info,
          background: colors.infoSubtle,
          dense: true,
        ),
      if (preview != null && preview.dueDate != null)
        Pill(
          label: l10n.dueOn(
            DateLabels.day(preview.dueDate!, widget.today, l10n,
                arabic: arabic),
          ),
          icon: Icons.flag_outlined,
          foreground: colors.warning,
          background: colors.warningSubtle,
          dense: true,
        ),
      if (preview != null && preview.priority != TaskPriority.none)
        PriorityFlag(
          level: preview.priority.index,
          label: DateLabels.priority(preview.priority, l10n),
        ),
      if (preview != null)
        for (final tag in preview.tags)
          Pill(
            label: '#$tag',
            foreground: colors.textSecondary,
            background: colors.surfaceSubtle,
            dense: true,
          ),
    ];

    return Container(
      margin: const EdgeInsetsDirectional.fromSTEB(20, 4, 20, 0),
      padding: const EdgeInsetsDirectional.fromSTEB(6, 2, 10, 2),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 8, end: 4),
                child: Icon(Icons.add_rounded, size: 18, color: colors.accent),
              ),
              Expanded(
                child: TextField(
                  controller: _controller,
                  focusNode: widget.focusNode,
                  onChanged: _onChanged,
                  onSubmitted: (_) => _submit(),
                  textInputAction: TextInputAction.done,
                  style: Theme.of(context).textTheme.bodyMedium,
                  decoration: InputDecoration(
                    filled: false,
                    isDense: true,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    hintText: l10n.quickAddHint,
                    hintStyle: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: colors.textMuted),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // The hint is the first thing that has to give on a narrow
              // window: the field keeps its room and the hint trims itself.
              Flexible(
                child: Text(
                  l10n.quickAddHelp,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .labelSmall
                      ?.copyWith(color: colors.textMuted),
                ),
              ),
            ],
          ),
          if (pills.isNotEmpty)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(30, 0, 4, 8),
              child: Wrap(spacing: 6, runSpacing: 6, children: pills),
            ),
        ],
      ),
    );
        },
      ),
    );
  }
}
