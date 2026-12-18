import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:todo_tasks/app/shell/presentation/sidebar.dart';
import 'package:todo_tasks/features/settings/domain/app_settings.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/task_row.dart';

import '../helpers.dart';

/// The window the app gets on a phone, where the sidebar is a drawer.
const Size phone = Size(390, 844);

/// Empty space: below the single task row, inside the list, away from the
/// header's controls.
const Offset emptySpace = Offset(195, 600);

List<Task> seed() => <Task>[
  makeTask(
    id: 'a',
    title: 'Review the deck',
    scheduled: DateTime(2026, 12, 8),
    sortIndex: 1,
  ),
];

void main() {
  late TestHarness harness;

  setUp(() async {
    harness = await createHarness(tasks: seed());
  });

  tearDown(() async {
    await harness.dispose();
  });

  /// Bounded pumps, never pumpAndSettle: a settle loop waits for every
  /// animation a platform decides to keep running, and may never return.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> pumpPhone(WidgetTester tester, {TestHarness? withHarness}) async {
    tester.view.physicalSize = phone;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget((withHarness ?? harness).app);
    await settle(tester);
  }

  /// One deliberate swipe: down, three moves, up.
  Future<void> swipe(
    WidgetTester tester,
    Offset from, {
    required Offset by,
  }) async {
    final TestGesture gesture = await tester.startGesture(from);
    for (var i = 0; i < 3; i++) {
      await gesture.moveBy(by / 3);
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await settle(tester);
  }

  /// The same app in Arabic. Built through runAsync: the harness touches the
  /// disk, and a widget test's own clock never lets real I/O finish.
  Future<TestHarness> arabicHarness(WidgetTester tester) async {
    final TestHarness arabic = (await tester.runAsync(
      () => createHarness(language: AppLanguage.arabic, tasks: seed()),
    ))!;
    return arabic;
  }

  testWidgets('phone, English: a rightward swipe on empty space opens the drawer', (
    WidgetTester tester,
  ) async {
    await pumpPhone(tester);
    expect(find.byType(Sidebar), findsNothing);

    await swipe(tester, emptySpace, by: const Offset(140, 0));

    expect(find.byType(Sidebar), findsOneWidget);
  });

  testWidgets('phone, English: a leftward swipe on empty space opens nothing', (
    WidgetTester tester,
  ) async {
    await pumpPhone(tester);

    await swipe(tester, emptySpace, by: const Offset(-140, 0));

    expect(find.byType(Sidebar), findsNothing);
  });

  testWidgets('phone, Arabic: a leftward swipe on empty space opens the drawer', (
    WidgetTester tester,
  ) async {
    final TestHarness arabic = await arabicHarness(tester);
    await pumpPhone(tester, withHarness: arabic);
    expect(find.byType(Sidebar), findsNothing);

    await swipe(tester, emptySpace, by: const Offset(-140, 0));

    expect(find.byType(Sidebar), findsOneWidget);
    await tester.runAsync(arabic.dispose);
  });

  testWidgets('phone, Arabic: a rightward swipe on empty space opens nothing', (
    WidgetTester tester,
  ) async {
    final TestHarness arabic = await arabicHarness(tester);
    await pumpPhone(tester, withHarness: arabic);

    await swipe(tester, emptySpace, by: const Offset(140, 0));

    expect(find.byType(Sidebar), findsNothing);
    await tester.runAsync(arabic.dispose);
  });

  testWidgets('phone: a swipe on a task row does the row action, not the drawer', (
    WidgetTester tester,
  ) async {
    await pumpPhone(tester);

    final Finder row = find.widgetWithText(TaskRow, 'Review the deck');
    expect(row, findsOneWidget);
    await swipe(tester, tester.getCenter(row), by: const Offset(160, 0));

    // The row's own swipe (start to end) marks the task done...
    final Task task = harness.repo.tasks.firstWhere((Task t) => t.id == 'a');
    expect(task.status, TaskStatus.done);
    // ...and the drawer stays shut.
    expect(find.byType(Sidebar), findsNothing);
  });

  testWidgets('phone: a short deliberate swipe opens, a twitch does not', (
    WidgetTester tester,
  ) async {
    await pumpPhone(tester);

    // Less than the 48 pixels the drawer asks for: nothing happens.
    await swipe(tester, emptySpace, by: const Offset(30, 0));
    expect(find.byType(Sidebar), findsNothing);

    // One short flick, well under half the screen: open.
    await swipe(tester, emptySpace, by: const Offset(70, 0));
    expect(find.byType(Sidebar), findsOneWidget);
  });

  testWidgets('phone: a vertical drag on empty space opens nothing', (
    WidgetTester tester,
  ) async {
    await pumpPhone(tester);

    await swipe(tester, emptySpace, by: const Offset(0, -220));

    expect(find.byType(Sidebar), findsNothing);
  });

  testWidgets('phone: a swipe that starts in the system gesture area is left alone', (
    WidgetTester tester,
  ) async {
    // Android gesture navigation keeps the edges for "back".
    tester.view.systemGestureInsets = const FakeViewPadding(left: 24, right: 24);
    await pumpPhone(tester);

    await swipe(tester, const Offset(10, 600), by: const Offset(140, 0));
    expect(find.byType(Sidebar), findsNothing);

    // One finger's width further in, the same swipe is ours.
    await swipe(tester, const Offset(120, 600), by: const Offset(140, 0));
    expect(find.byType(Sidebar), findsOneWidget);
  });

  testWidgets('desktop: a wide window has no drawer to swipe open', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(harness.app);
    await settle(tester);

    await swipe(tester, const Offset(700, 600), by: const Offset(200, 0));

    expect(find.byType(Drawer), findsNothing);
    // The sidebar is simply on screen, as before.
    expect(find.byType(Sidebar), findsOneWidget);
  });
}
