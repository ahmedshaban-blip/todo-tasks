import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/shared/widgets/layouts/dialog_frame.dart';
import 'package:todo_tasks/app/shell/presentation/sidebar.dart';
import 'package:todo_tasks/app/shell/presentation/sidebar_parts.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/status_circle.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/task_row.dart';

import '../helpers.dart';

/// The same window the app gets on a phone. Nothing here may assume the
/// 1360x860 desktop window: the sidebar has to become a drawer, the header has
/// to stack, and a task has to be completable with one finger.
const Size phone = Size(390, 844);

void main() {
  late TestHarness harness;

  setUp(() async {
    harness = await createHarness(
      tasks: <Task>[
        makeTask(
          id: 'a',
          title: 'Review the deck',
          scheduled: DateTime(2026, 12, 8),
          sortIndex: 1,
        ),
        makeTask(
          id: 'b',
          title: 'Call the bank',
          due: DateTime(2026, 12, 10),
          sortIndex: 2,
        ),
      ],
    );
  });

  tearDown(() async {
    await harness.dispose();
  });

  Future<void> pumpPhone(WidgetTester tester) async {
    tester.view.physicalSize = phone;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(harness.app);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'phone: the drawer reaches every view and a task can be completed',
    (WidgetTester tester) async {
      await pumpPhone(tester);

      // No room for a fixed column at phone width: it is a drawer now.
      expect(find.byType(Sidebar), findsNothing);
      expect(find.byIcon(Icons.menu_rounded), findsOneWidget);

      Future<void> openDrawer() async {
        await tester.tap(find.byIcon(Icons.menu_rounded));
        await tester.pumpAndSettle();
        expect(find.byType(Sidebar), findsOneWidget);
      }

      await openDrawer();
      expect(find.byType(SidebarItem), findsNWidgets(5));

      for (var i = 0; i < 5; i++) {
        await openDrawer();
        await tester.tap(find.byType(SidebarItem).at(i));
        await tester.pumpAndSettle();
        // Choosing a view closes the drawer and puts the shell back on screen.
        // Some views are legitimately empty in this fixture, so the list is
        // checked by the shell coming back, not by a row count.
        expect(find.byType(Sidebar), findsNothing);
        expect(find.byIcon(Icons.menu_rounded), findsOneWidget);
      }

      // Back to the first view, which holds the task scheduled for today.
      await openDrawer();
      await tester.tap(find.byType(SidebarItem).first);
      await tester.pumpAndSettle();

      final row = find.widgetWithText(TaskRow, 'Review the deck');
      expect(row, findsOneWidget);

      final ring = find.descendant(
        of: row,
        matching: find.byType(StatusCircle),
      );
      // A finger target, not a mouse target: a tap 18 pixels off the ring's
      // centre still lands on the control, which a 22 pixel mouse target would
      // not catch.
      final centre = tester.getCenter(ring);
      await tester.tapAt(centre + const Offset(18, 0));
      await tester.pumpAndSettle();

      final completed = harness.repo.tasks.firstWhere(
        (Task task) => task.id == 'a',
      );
      expect(completed.status, TaskStatus.done);
    },
  );

  testWidgets('phone: the editor dialog stays above the on-screen keyboard', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = phone;
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(harness.app);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(TaskRow, 'Review the deck'));
    await tester.pumpAndSettle();

    // The Dialog widget itself fills the screen; the surface it draws is the
    // frame inside it.
    final dialog = find
        .descendant(
          of: find.byType(DialogFrame),
          matching: find.byType(Material),
        )
        .first;
    expect(dialog, findsOneWidget);
    // The keyboard occupies the bottom 300 pixels: the dialog has to sit
    // entirely above it, and its body scrolls so every field stays reachable.
    expect(
      tester.getRect(dialog).bottom,
      lessThanOrEqualTo(phone.height - 300),
    );
    expect(tester.getRect(dialog).top, greaterThanOrEqualTo(0));
    expect(find.byType(SingleChildScrollView), findsWidgets);
  });
}
