import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/features/reminders/domain/entities/reminder_availability.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/editor/task_editor_dialog.dart';
import 'package:todo_tasks/theme/app_theme.dart';

import '../reminders/fake_service.dart';

/// The editor with the two new fields in it, in both languages: the reminder
/// control and the repeat chips have to be there, translated, and reachable on
/// a phone.
const Size phone = Size(360, 780);

void main() {
  Future<void> openEditor(
    WidgetTester tester, {
    required Locale locale,
    required FakeReminderService service,
  }) async {
    tester.view.physicalSize = phone;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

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
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showTaskEditor(
                  context,
                  today: DateTime(2026, 12, 8),
                  reminders: service,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('the English editor offers a reminder and a repeat', (
    tester,
  ) async {
    final service = FakeReminderService();
    await openEditor(tester, locale: const Locale('en'), service: service);

    expect(find.text('Remind me'), findsOneWidget);
    expect(find.text('No reminder'), findsOneWidget);
    expect(find.text('Repeat'), findsOneWidget);
    expect(find.text('Does not repeat'), findsOneWidget);
    expect(find.text('Daily'), findsOneWidget);
    expect(find.text('Weekly'), findsOneWidget);
    expect(find.text('Monthly'), findsOneWidget);
    // With no scheduled day the repeat says why it is inert.
    expect(find.textContaining('Set a scheduled day first'), findsOneWidget);
  });

  testWidgets('the Arabic editor says the same things in Arabic', (
    tester,
  ) async {
    final service = FakeReminderService();
    await openEditor(tester, locale: const Locale('ar'), service: service);

    expect(find.text('ذكّرني'), findsOneWidget);
    expect(find.text('بدون تذكير'), findsOneWidget);
    expect(find.text('التكرار'), findsOneWidget);
    expect(find.text('بدون تكرار'), findsOneWidget);
    expect(find.text('يوميًا'), findsOneWidget);
    expect(find.text('أسبوعيًا'), findsOneWidget);
    expect(find.text('شهريًا'), findsOneWidget);
  });

  testWidgets('turning the reminder on asks for the permission, once', (
    tester,
  ) async {
    final service = FakeReminderService(
      availability: const ReminderAvailability(
        permission: ReminderPermission.denied,
        precision: ReminderPrecision.inexact,
      ),
      afterRequest: const ReminderAvailability(
        permission: ReminderPermission.granted,
        precision: ReminderPrecision.exact,
      ),
    );
    await openEditor(tester, locale: const Locale('en'), service: service);

    await tester.ensureVisible(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(service.permissionRequests, 1);
    expect(find.text('No reminder'), findsNothing);
    expect(find.textContaining('Notifications are off'), findsNothing);
  });

  testWidgets('a refused permission is stated instead of promised', (
    tester,
  ) async {
    final service = FakeReminderService(
      availability: const ReminderAvailability(
        permission: ReminderPermission.denied,
        precision: ReminderPrecision.inexact,
      ),
      afterRequest: const ReminderAvailability(
        permission: ReminderPermission.denied,
        precision: ReminderPrecision.inexact,
      ),
    );
    await openEditor(tester, locale: const Locale('en'), service: service);

    await tester.ensureVisible(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(find.textContaining('Notifications are off'), findsOneWidget);
  });

  testWidgets('a platform without reminders says so', (tester) async {
    final service = FakeReminderService(
      availability: ReminderAvailability.unsupported,
    );
    await openEditor(tester, locale: const Locale('en'), service: service);

    await tester.ensureVisible(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(find.textContaining('Reminders arrive on Android'), findsOneWidget);
    expect(service.permissionRequests, 0);
  });
}
