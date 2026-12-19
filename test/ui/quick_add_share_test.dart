import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/features/tasks/domain/quick_add_parser.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/quick_add_field.dart';
import 'package:todo_tasks/theme/app_theme.dart';

/// A share lands in the quick add field as a draft: the parser's reading is
/// visible, and no task exists until the person presses Enter.
void main() {
  Future<List<QuickAddResult>> pump(
    WidgetTester tester, {
    String? initialText,
    Locale locale = const Locale('en'),
  }) async {
    final submitted = <QuickAddResult>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(
          brightness: Brightness.light,
          arabic: locale.languageCode == 'ar',
        ),
        locale: locale,
        supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
        localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: Scaffold(
          body: QuickAddField(
            today: DateTime(2026, 12, 8),
            initialText: initialText,
            onSubmit: submitted.add,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return submitted;
  }

  testWidgets('shared text becomes an editable draft, not a task', (
    tester,
  ) async {
    final submitted = await pump(tester, initialText: 'call the bank tomorrow');
    expect(find.text('call the bank tomorrow'), findsOneWidget);
    // The parser already read the date, so the draft shows what it understood.
    expect(find.textContaining('Tomorrow'), findsWidgets);
    expect(submitted, isEmpty);
  });

  testWidgets('Enter is what creates the task', (tester) async {
    final submitted = await pump(tester, initialText: 'call the bank tomorrow');
    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(submitted.length, 1);
    expect(submitted.single.title, 'call the bank');
    expect(submitted.single.scheduledDate, DateTime(2026, 12, 9));
  });

  testWidgets('a widget tap with no text leaves the field empty', (
    tester,
  ) async {
    final submitted = await pump(tester);
    expect(find.text('call the bank tomorrow'), findsNothing);
    expect(submitted, isEmpty);
  });
}
