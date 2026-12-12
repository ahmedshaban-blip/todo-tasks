import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/theme/app_theme.dart';
import 'package:todo_tasks/app/shell/presentation/shortcuts_dialog.dart';
import 'package:todo_tasks/shared/widgets/inputs/key_cap.dart';

void main() {
  Future<AppLocalizations> openShortcuts(WidgetTester tester) async {
    late AppLocalizations l10n;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(brightness: Brightness.light, arabic: false),
        locale: const Locale('en'),
        supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
        localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: Scaffold(
          body: Builder(
            builder: (context) {
              l10n = context.l10n;
              return Center(
                child: TextButton(
                  onPressed: () => showShortcutsDialog(context),
                  child: const Text('open'),
                ),
              );
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return l10n;
  }

  testWidgets('every shortcut in the key map is listed with its keys', (
    tester,
  ) async {
    final l10n = await openShortcuts(tester);

    expect(find.text(l10n.shortcutsTitle), findsOneWidget);
    final labels = <String>[
      l10n.shortcutNewTask,
      l10n.shortcutSearch,
      l10n.shortcutPalette,
      l10n.shortcutUndo,
      l10n.shortcutViews,
      l10n.shortcutToggleDone,
      l10n.shortcutEdit,
      l10n.shortcutDelete,
      l10n.shortcutMoveSelection,
      l10n.shortcutSettings,
      l10n.shortcutHelp,
      l10n.shortcutClose,
    ];
    for (final label in labels) {
      expect(find.text(label), findsOneWidget, reason: label);
    }

    expect(find.byType(KeyCap), findsNWidgets(21));
    for (final key in <String>[
      'Ctrl',
      'N',
      'F',
      'K',
      'Z',
      'Space',
      'Enter',
      'Del',
      'Esc',
    ]) {
      expect(find.text(key), findsWidgets, reason: key);
    }
  });

  testWidgets('the dialog closes again', (tester) async {
    final l10n = await openShortcuts(tester);
    expect(find.text(l10n.shortcutsTitle), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text(l10n.shortcutsTitle), findsNothing);
  });
}
