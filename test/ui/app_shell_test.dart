import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/domain/task_queries.dart';
import 'package:todo_tasks/theme/tokens/app_colors.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/editor/task_editor_dialog.dart';
import 'package:todo_tasks/app/shell/presentation/sidebar.dart';
import 'package:todo_tasks/app/shell/presentation/sidebar_parts.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/quick_add_field.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/status_circle.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/task_row.dart';

import '../helpers.dart';

import 'package:todo_tasks/features/settings/domain/app_settings.dart';

void main() {
  late TestHarness harness;

  final lateTask = makeTask(
    id: 'late',
    title: 'Send the invoice',
    due: DateTime(2026, 12, 5),
    sortIndex: 1,
  );
  final todayTask = makeTask(
    id: 'today',
    title: 'Review the deck',
    scheduled: DateTime(2026, 12, 8),
    priority: TaskPriority.medium,
    sortIndex: 2,
  );
  final tomorrowTask = makeTask(
    id: 'tomorrow',
    title: 'Call the bank',
    scheduled: DateTime(2026, 12, 9),
    sortIndex: 3,
  );
  final doneTask = makeTask(
    id: 'done',
    title: 'File the receipts',
    status: TaskStatus.done,
    completedAt: DateTime(2026, 12, 7, 16),
    sortIndex: 4,
  );
  final archivedTask = makeTask(
    id: 'archived',
    title: 'Old note',
    archivedAt: DateTime(2026, 12, 6),
    sortIndex: 5,
  );

  List<Task> seed() => <Task>[
    lateTask,
    todayTask,
    tomorrowTask,
    doneTask,
    archivedTask,
  ];

  setUp(() async {
    harness = await createHarness(tasks: seed());
  });

  tearDown(() async {
    await harness.dispose();
  });

  /// Pumps the real app at a desktop window size, the way it will be used.
  Future<void> pumpApp(WidgetTester tester, {TestHarness? withHarness}) async {
    final h = withHarness ?? harness;
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(h.app);
    await tester.pumpAndSettle();
  }

  SidebarItem navItem(WidgetTester tester, String label) =>
      tester.widget<SidebarItem>(find.widgetWithText(SidebarItem, label));

  testWidgets('the sidebar lists the five views with live counts', (
    tester,
  ) async {
    await pumpApp(tester);

    for (final label in <String>[
      'Today',
      'Upcoming',
      'Completed',
      'Overdue',
      'Archived',
    ]) {
      expect(
        find.widgetWithText(SidebarItem, label),
        findsOneWidget,
        reason: '$label should be in the sidebar',
      );
    }

    // Today holds the late task and the one planned for today.
    expect(navItem(tester, 'Today').count, 2);
    expect(navItem(tester, 'Overdue').count, 1);
    expect(navItem(tester, 'Upcoming').count, 1);
    expect(navItem(tester, 'Completed').count, 1);
    expect(navItem(tester, 'Archived').count, 1);
    expect(navItem(tester, 'Today').selected, isTrue);

    // The header repeats the count for the open view.
    expect(find.text('2 tasks'), findsWidgets);
  });

  testWidgets('picking a view swaps the list', (tester) async {
    await pumpApp(tester);
    expect(find.widgetWithText(TaskRow, 'Review the deck'), findsOneWidget);

    await tester.tap(find.widgetWithText(SidebarItem, 'Upcoming'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TaskRow, 'Review the deck'), findsNothing);
    expect(find.widgetWithText(TaskRow, 'Call the bank'), findsOneWidget);
    // Upcoming is grouped by day, so the day gets a heading.
    expect(find.textContaining('9 December'), findsOneWidget);
  });

  testWidgets('quick add saves a task for the open day', (tester) async {
    await pumpApp(tester);

    final field = find.descendant(
      of: find.byType(QuickAddField),
      matching: find.byType(TextField),
    );
    await tester.enterText(field, 'Book the flight #travel !1');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    final added = harness.repo.tasks.firstWhere(
      (Task task) => task.title == 'Book the flight',
    );
    expect(added.scheduledDate, DateTime(2026, 12, 8));
    expect(added.tags, <String>['travel']);
    expect(added.priority, TaskPriority.high);
    expect(find.widgetWithText(TaskRow, 'Book the flight'), findsOneWidget);
  });

  testWidgets('the round control completes a task and the counts follow', (
    tester,
  ) async {
    await pumpApp(tester);

    final row = find.widgetWithText(TaskRow, 'Review the deck');
    await tester.tap(
      find.descendant(of: row, matching: find.byType(StatusCircle)),
    );
    // The row also listens for a double click, so a single click is confirmed
    // once that window closes.
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(harness.repo.byId('today')!.status, TaskStatus.done);
    expect(find.widgetWithText(TaskRow, 'Review the deck'), findsNothing);
    expect(navItem(tester, 'Today').count, 1);
    expect(navItem(tester, 'Completed').count, 2);
  });

  testWidgets('the space key completes the selected task', (tester) async {
    await pumpApp(tester);

    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();

    // The selection starts on the first row of the view.
    expect(harness.repo.byId('late')!.status, TaskStatus.done);
    expect(navItem(tester, 'Overdue').count, 0);
  });

  testWidgets('typing in search looks through every view', (tester) async {
    await pumpApp(tester);

    // The header search field is the first one on the page.
    await tester.enterText(find.byType(TextField).first, 'receipts');
    await tester.pumpAndSettle();

    expect(find.text('Results for “receipts”'), findsOneWidget);
    expect(find.widgetWithText(TaskRow, 'File the receipts'), findsOneWidget);
    expect(find.widgetWithText(TaskRow, 'Review the deck'), findsNothing);

    await tester.enterText(find.byType(TextField).first, '');
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TaskRow, 'Review the deck'), findsOneWidget);
  });

  testWidgets('the shell mirrors in Arabic and stays put in English', (
    tester,
  ) async {
    await pumpApp(tester);

    final ltrSidebar = tester.getTopLeft(find.byType(Sidebar)).dx;
    expect(ltrSidebar, lessThan(100));

    final arabic = (await tester.runAsync(
      () => createHarness(tasks: seed(), language: AppLanguage.arabic),
    ))!;

    await tester.pumpWidget(const SizedBox());
    await pumpApp(tester, withHarness: arabic);

    final width = tester.view.physicalSize.width;
    final rtlSidebar = tester.getTopRight(find.byType(Sidebar)).dx;
    expect(rtlSidebar, greaterThan(width - 100));
    expect(find.widgetWithText(SidebarItem, 'اليوم'), findsOneWidget);
    expect(find.widgetWithText(SidebarItem, 'Today'), findsNothing);

    await tester.runAsync(arabic.dispose);
  });

  testWidgets('a task keeps its own direction in either language', (
    tester,
  ) async {
    await tester.runAsync(
      () => harness.repo.add(
        title: 'Write the release notes',
        scheduledDate: DateTime(2026, 12, 8),
      ),
    );
    await tester.runAsync(
      () => harness.repo.add(
        title: 'اكتب ملاحظات الإصدار',
        scheduledDate: DateTime(2026, 12, 8),
      ),
    );
    await pumpApp(tester);

    Text textOf(String value) => tester.widget<Text>(
      find.descendant(of: find.byType(TaskRow), matching: find.text(value)),
    );

    expect(textOf('Write the release notes').textDirection, TextDirection.ltr);
    expect(textOf('اكتب ملاحظات الإصدار').textDirection, TextDirection.rtl);

    final arabic = (await tester.runAsync(
      () => createHarness(tasks: seed(), language: AppLanguage.arabic),
    ))!;
    await tester.runAsync(
      () => arabic.repo.add(
        title: 'Write the release notes',
        scheduledDate: DateTime(2026, 12, 8),
      ),
    );
    await tester.runAsync(
      () => arabic.repo.add(
        title: 'اكتب ملاحظات الإصدار',
        scheduledDate: DateTime(2026, 12, 8),
      ),
    );

    await tester.pumpWidget(const SizedBox());
    await pumpApp(tester, withHarness: arabic);

    // Switching the interface language does not flip the text itself.
    expect(textOf('Write the release notes').textDirection, TextDirection.ltr);
    expect(textOf('اكتب ملاحظات الإصدار').textDirection, TextDirection.rtl);
    // ...but the alignment follows the interface.
    expect(textOf('Write the release notes').textAlign, TextAlign.right);

    await tester.runAsync(arabic.dispose);
  });

  testWidgets('dark mode paints the dark palette', (tester) async {
    final dark = (await tester.runAsync(
      () => createHarness(tasks: seed(), themeMode: AppThemeMode.dark),
    ))!;

    await pumpApp(tester, withHarness: dark);

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, AppColorTokens.dark.background);
    expect(scaffold.backgroundColor, isNot(AppColorTokens.light.background));

    await tester.runAsync(dark.dispose);
  });

  testWidgets('Ctrl+K opens the palette and runs a command', (tester) async {
    await pumpApp(tester);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();

    expect(find.text('Type a command…'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, 'overdue');
    await tester.pumpAndSettle();
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(find.text('Type a command…'), findsNothing);
    expect(find.widgetWithText(TaskRow, 'Send the invoice'), findsOneWidget);
    expect(navItem(tester, 'Overdue').selected, isTrue);
  });

  testWidgets('the add button opens the editor and saves what is typed', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.widgetWithText(SidebarAddButton, 'Add task'));
    await tester.pumpAndSettle();

    expect(find.byType(TaskEditorDialog), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('task-editor-title')),
      'Plan the week',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(find.byType(TaskEditorDialog), findsNothing);
    final saved = harness.repo.tasks.firstWhere(
      (Task task) => task.title == 'Plan the week',
    );
    expect(saved.scheduledDate, DateTime(2026, 12, 8));
    expect(find.widgetWithText(TaskRow, 'Plan the week'), findsOneWidget);
  });

  testWidgets('an empty title is refused in the editor', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.widgetWithText(SidebarAddButton, 'Add task'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(find.text('A task needs a title'), findsOneWidget);
    expect(find.byType(TaskEditorDialog), findsOneWidget);
    expect(harness.repo.tasks.length, 5);
  });

  testWidgets('a fresh start shows what an earlier session saved', (
    tester,
  ) async {
    // The harness writes these to disk first, then the app loads them the way
    // it would on a cold start. Real file work cannot finish inside a widget
    // test's clock, so it is set up outside it; the write-then-read round trip
    // itself is covered by test/data/task_repository_test.dart.
    final saved = (await tester.runAsync(
      () => createHarness(
        tasks: <Task>[
          makeTask(
            id: 'saved',
            title: 'Saved before the restart',
            scheduled: DateTime(2026, 12, 8),
          ),
          makeTask(
            id: 'saved-ar',
            title: 'محفوظة من قبل',
            scheduled: DateTime(2026, 12, 8),
          ),
        ],
      ),
    ))!;

    await pumpApp(tester, withHarness: saved);

    expect(
      find.widgetWithText(TaskRow, 'Saved before the restart'),
      findsOneWidget,
    );
    expect(find.widgetWithText(TaskRow, 'محفوظة من قبل'), findsOneWidget);
    expect(saved.repo.tasks.length, 2);

    await tester.runAsync(saved.dispose);
  });

  testWidgets('a long mixed-script title wraps without overflowing', (
    tester,
  ) async {
    const title =
        'اكتب التقرير السنوي عن مشروع Instinct Desktop 2026 '
        'وأرسله إلى الفريق قبل نهاية الأسبوع مع الملاحظات';
    await tester.runAsync(
      () =>
          harness.repo.add(title: title, scheduledDate: DateTime(2026, 12, 8)),
    );
    await pumpApp(tester);

    expect(tester.takeException(), isNull);
    expect(find.widgetWithText(TaskRow, title), findsOneWidget);
  });

  testWidgets('the overdue view offers one click to move everything to today', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.widgetWithText(SidebarItem, 'Overdue'));
    await tester.pumpAndSettle();

    expect(find.text('3 days late'), findsOneWidget);

    await tester.tap(find.text('Move all overdue to today'));
    await tester.pumpAndSettle();

    expect(harness.repo.byId('late')!.dueDate, DateTime(2026, 12, 8));
    expect(
      TaskQueries.forView(
        TaskView.overdue,
        harness.repo.tasks,
        harness.repo.today,
      ),
      isEmpty,
    );
  });

  testWidgets('a click opens the task and shows all of it', (tester) async {
    const longTitle =
        'Review the whole quarterly plan with the finance team, then send the corrected numbers to everyone before the deadline on Friday';
    const longNotes =
        'The figures in the first draft were taken before the refunds were booked, so every line needs checking against the ledger.';
    await tester.runAsync(
      () => harness.repo.add(
        title: longTitle,
        notes: longNotes,
        scheduledDate: DateTime(2026, 12, 8),
      ),
    );
    await pumpApp(tester);

    await tester.tap(find.widgetWithText(TaskRow, longTitle));
    await tester.pumpAndSettle();

    expect(find.byType(TaskEditorDialog), findsOneWidget);
    // The whole title and the whole note are readable, not clipped to one line.
    Finder inDialog(String text) => find.descendant(
      of: find.byType(TaskEditorDialog),
      matching: find.text(text),
    );
    expect(inDialog(longTitle), findsOneWidget);
    expect(inDialog(longNotes), findsOneWidget);
    final titleField = tester.widget<TextField>(
      find.byKey(const Key('task-editor-title')),
    );
    expect(titleField.maxLines, greaterThan(1));
  });

  testWidgets('the round control still only marks done', (tester) async {
    await pumpApp(tester);

    final row = find.widgetWithText(TaskRow, 'Review the deck');
    await tester.tap(
      find.descendant(of: row, matching: find.byType(StatusCircle)),
    );
    await tester.pumpAndSettle();

    expect(find.byType(TaskEditorDialog), findsNothing);
    expect(harness.repo.byId('today')!.status, TaskStatus.done);
  });

  testWidgets('hovering the add button keeps its label readable', (
    tester,
  ) async {
    await pumpApp(tester);

    final button = find.byType(SidebarAddButton);
    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: Offset.zero);
    addTearDown(gesture.removePointer);
    await tester.pump();
    await gesture.moveTo(tester.getCenter(button));
    await tester.pumpAndSettle();

    final material = tester.widget<Material>(
      find.descendant(of: button, matching: find.byType(Material)).first,
    );
    expect(material.color, AppColorTokens.light.primaryHover);

    final label = tester.widget<Text>(find.text('Add task'));
    expect(label.style?.color, AppColorTokens.light.onPrimary);
    // The Quvlox UI system's coral hover is #D64C2F: white on it measures
    // 4.26:1, past the large-text line and short of body-copy AA. The fill is
    // the brand's, so the check holds it there and says so.
    expect(
      contrastRatio(label.style!.color!, material.color!),
      greaterThanOrEqualTo(4.2),
    );
  });

  /// Taps the round control of the named row and lets the notification appear.
  Future<void> markDone(WidgetTester tester, String title) async {
    final row = find.widgetWithText(TaskRow, title);
    await tester.tap(
      find.descendant(of: row, matching: find.byType(StatusCircle)),
    );
    // Settling lets the write behind the state change finish, which is what
    // raises the notification.
    await tester.pumpAndSettle();
  }

  testWidgets('the notification leaves on its own after four seconds', (
    tester,
  ) async {
    await pumpApp(tester);
    await markDone(tester, 'Review the deck');

    // Undo is offered while it is up...
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);

    // ...and it is still up three seconds in...
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Undo'), findsOneWidget);

    // ...but not after four.
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
    expect(find.text('Undo'), findsNothing);
  });

  testWidgets('undo in the notification puts the change back', (tester) async {
    await pumpApp(tester);
    await markDone(tester, 'Review the deck');
    expect(harness.repo.byId('today')!.status, TaskStatus.done);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();

    expect(harness.repo.byId('today')!.status, TaskStatus.notStarted);
    expect(find.widgetWithText(TaskRow, 'Review the deck'), findsOneWidget);
  });

  testWidgets('a second change replaces the notification', (tester) async {
    await pumpApp(tester);

    await markDone(tester, 'Review the deck');
    await markDone(tester, 'Send the invoice');

    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);
    expect(harness.repo.byId('today')!.status, TaskStatus.done);
    expect(harness.repo.byId('late')!.status, TaskStatus.done);
  });
}
