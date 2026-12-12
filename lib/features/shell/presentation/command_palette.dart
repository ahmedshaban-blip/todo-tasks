import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/utils/arabic_text.dart';
import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/theme/tokens/app_colors.dart';
import 'package:todo_tasks/shared/widgets/inputs/bidi_text.dart';
import 'package:todo_tasks/shared/widgets/layouts/dialog_frame.dart';
import 'package:todo_tasks/features/shell/presentation/palette_command.dart';
import 'package:todo_tasks/features/shell/presentation/palette_row.dart';
import 'package:todo_tasks/features/shell/presentation/cubit/command_palette_cubit.dart';

export 'package:todo_tasks/features/shell/presentation/palette_command.dart';

/// Ctrl+K: every action in one list, searchable in Arabic or English.
Future<String?> showCommandPalette(
  BuildContext context, {
  required List<PaletteCommand> commands,
}) {
  return showDialog<String>(
    context: context,
    builder: (context) => _CommandPalette(commands: commands),
  );
}

class _CommandPalette extends StatefulWidget {
  const _CommandPalette({required this.commands});

  final List<PaletteCommand> commands;

  @override
  State<_CommandPalette> createState() => _CommandPaletteState();
}

class _CommandPaletteState extends State<_CommandPalette> {
  final TextEditingController _controller = TextEditingController();
  late final CommandPaletteCubit _cubit = CommandPaletteCubit();

  @override
  void dispose() {
    _cubit.close();
    _controller.dispose();
    super.dispose();
  }

  List<PaletteCommand> get _filtered {
    final query = _controller.text.trim();
    if (query.isEmpty) return widget.commands;
    return widget.commands
        .where((command) => ArabicText.matches(command.label, query))
        .toList();
  }

  void _run(PaletteCommand command) => Navigator.of(context).pop(command.id);

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final results = _filtered;
    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      _cubit.down(results.length);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      _cubit.up(results.length);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      Navigator.of(context).maybePop();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<CommandPaletteCubit>.value(
      value: _cubit,
      child: BlocBuilder<CommandPaletteCubit, int>(
        builder: (context, selected) {
          final colors = context.colors;
          final l10n = context.l10n;
          final results = _filtered;
          final index = results.isEmpty
              ? 0
              : selected.clamp(0, results.length - 1);

          return DialogFrame(
            title: l10n.commandPalette,
            icon: Icons.keyboard_command_key_outlined,
            maxWidth: 520,
            padded: false,
            child: Focus(
              onKeyEvent: _onKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 8),
                    child: TextField(
                      controller: _controller,
                      autofocus: true,
                      onChanged: (_) => _cubit.reset(),
                      onSubmitted: (_) {
                        if (results.isNotEmpty) _run(results[index]);
                      },
                      style: Theme.of(context).textTheme.bodyMedium,
                      decoration: InputDecoration(
                        hintText: l10n.commandHint,
                        prefixIcon: Icon(
                          Icons.search,
                          size: 18,
                          color: colors.textMuted,
                        ),
                      ),
                    ),
                  ),
                  for (var i = 0; i < results.length; i++)
                    PaletteRow(
                      command: results[i],
                      selected: i == index,
                      onTap: () => _run(results[i]),
                      onHover: () => _cubit.select(i),
                    ),
                  if (results.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: BidiText(
                        l10n.searchNoResults,
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: colors.textMuted),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
