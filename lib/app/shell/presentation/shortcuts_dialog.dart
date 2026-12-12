import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/shared/widgets/inputs/bidi_text.dart';
import 'package:todo_tasks/shared/widgets/inputs/key_cap.dart';
import 'package:todo_tasks/shared/widgets/layouts/dialog_frame.dart';

/// The full key map, so the shortcuts are discoverable instead of folklore.
Future<void> showShortcutsDialog(BuildContext context) {
  final l10n = context.l10n;
  final rows = <(String, List<String>)>[
    (l10n.shortcutNewTask, <String>['Ctrl', 'N']),
    (l10n.shortcutSearch, <String>['Ctrl', 'F']),
    (l10n.shortcutPalette, <String>['Ctrl', 'K']),
    (l10n.shortcutUndo, <String>['Ctrl', 'Z']),
    (l10n.shortcutViews, <String>['Ctrl', '1', '5']),
    (l10n.shortcutToggleDone, <String>['Space']),
    (l10n.shortcutEdit, <String>['Enter']),
    (l10n.shortcutDelete, <String>['Del']),
    (l10n.shortcutMoveSelection, <String>['Up', 'Down']),
    (l10n.shortcutSettings, <String>['Ctrl', ',']),
    (l10n.shortcutHelp, <String>['Ctrl', '/']),
    (l10n.shortcutClose, <String>['Esc']),
  ];

  return showDialog<void>(
    context: context,
    builder: (context) => DialogFrame(
      title: l10n.shortcutsTitle,
      icon: Icons.keyboard_outlined,
      maxWidth: 480,
      child: Column(
        children: <Widget>[
          for (final row in rows)
            Padding(
              padding: const EdgeInsetsDirectional.only(bottom: 10),
              child: Row(
                children: <Widget>[
                  Expanded(child: BidiText(row.$1)),
                  const SizedBox(width: 12),
                  Wrap(
                    spacing: 4,
                    children: <Widget>[
                      for (final key in row.$2) KeyCap(label: key),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}
