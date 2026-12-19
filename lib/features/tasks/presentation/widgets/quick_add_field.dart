import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/features/tasks/domain/quick_add_parser.dart';
import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/features/tasks/presentation/cubit/quick_add_preview_cubit.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/quick_add_pills.dart';
import 'package:todo_tasks/theme/tokens/app_radius.dart';
import 'package:todo_tasks/theme/extensions/app_theme_extension.dart';

/// The one-line add field. It reads the date, priority and tags as you type and
/// shows what it understood, so the guess is visible before it is saved.
class QuickAddField extends StatefulWidget {
  const QuickAddField({
    super.key,
    required this.today,
    required this.onSubmit,
    this.focusNode,
    this.initialText,
  });

  final DateTime today;
  final void Function(QuickAddResult result) onSubmit;
  final FocusNode? focusNode;

  /// Text handed in from outside, such as a share: it becomes an editable draft
  /// with the parser's reading already shown, and nothing is saved until the
  /// person presses Enter.
  final String? initialText;

  @override
  State<QuickAddField> createState() => _QuickAddFieldState();
}

class _QuickAddFieldState extends State<QuickAddField> {
  late final QuickAddPreviewCubit _cubit = QuickAddPreviewCubit();
  static const QuickAddParser _parser = QuickAddParser();

  final TextEditingController _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    final initial = widget.initialText;
    if (initial == null || initial.isEmpty) return;
    _controller.text = initial;
    _controller.selection = TextSelection.collapsed(offset: initial.length);
    _onChanged(initial);
  }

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

          return Container(
            margin: const EdgeInsetsDirectional.fromSTEB(20, 4, 20, 0),
            padding: const EdgeInsetsDirectional.fromSTEB(6, 2, 10, 2),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: AppRadius.cardRadius,
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        start: 8,
                        end: 4,
                      ),
                      child: Icon(
                        Icons.add_rounded,
                        size: 18,
                        color: colors.accent,
                      ),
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
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 12,
                          ),
                          hintText: l10n.quickAddHint,
                          hintStyle: Theme.of(context).textTheme.bodyMedium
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
                        style: Theme.of(context).textTheme.labelSmall
                            ?.copyWith(color: colors.textMuted),
                      ),
                    ),
                  ],
                ),
                QuickAddPills(preview: preview, today: widget.today),
              ],
            ),
          );
        },
      ),
    );
  }
}
