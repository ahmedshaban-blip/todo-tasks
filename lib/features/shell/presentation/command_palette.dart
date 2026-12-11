import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/arabic_text.dart';
import 'package:todo_tasks/core/l10n/l10n.dart';
import 'package:todo_tasks/core/theme/app_colors.dart';
import 'package:todo_tasks/core/widgets/bidi_text.dart';
import 'package:todo_tasks/core/widgets/key_cap.dart';
import 'package:todo_tasks/core/widgets/dialog_frame.dart';

class PaletteCommand {
  const PaletteCommand({
    required this.id,
    required this.label,
    required this.icon,
    this.shortcut,
  });

  final String id;
  final String label;
  final IconData icon;
  final String? shortcut;
}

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
  int _index = 0;

  @override
  void dispose() {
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
      setState(() => _index = (results.isEmpty ? 0 : (_index + 1) % results.length));
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      setState(() => _index = (results.isEmpty ? 0 : (_index - 1 + results.length) % results.length));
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
    final colors = context.colors;
    final l10n = context.l10n;
    final results = _filtered;
    final index = results.isEmpty ? 0 : _index.clamp(0, results.length - 1);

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
                onChanged: (_) => setState(() => _index = 0),
                onSubmitted: (_) {
                  if (results.isNotEmpty) _run(results[index]);
                },
                style: Theme.of(context).textTheme.bodyMedium,
                decoration: InputDecoration(
                  hintText: l10n.commandHint,
                  prefixIcon: Icon(Icons.search, size: 18, color: colors.textMuted),
                ),
              ),
            ),
            for (var i = 0; i < results.length; i++)
              _PaletteRow(
                command: results[i],
                selected: i == index,
                onTap: () => _run(results[i]),
                onHover: () => setState(() => _index = i),
              ),
            if (results.isEmpty)
              Padding(
                padding: const EdgeInsets.all(20),
                child: BidiText(
                  l10n.searchNoResults,
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: colors.textMuted),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PaletteRow extends StatelessWidget {
  const _PaletteRow({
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
            borderRadius: BorderRadius.circular(8),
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
