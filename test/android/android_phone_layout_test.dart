import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/theme/tokens/app_typography.dart';
import 'package:todo_tasks/shared/widgets/layouts/dialog_frame.dart';
import 'package:todo_tasks/features/tasks/presentation/task_action.dart';
import 'package:todo_tasks/app/shell/presentation/sidebar.dart';
import 'package:todo_tasks/app/shell/presentation/sidebar_parts.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/quick_add_field.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/status_circle.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/task_row.dart';

import '../helpers.dart';

import 'package:todo_tasks/features/settings/domain/app_settings.dart';

/// A phone is not a small window. The sizes below are the logical widths
/// Android reports after the density is applied, from a 2016 320dp phone to a
/// current 480dp one, plus the same phone held sideways, where the shell
/// switches back to the wide layout with only 412 pixels of height.
class AndroidPhone {
  const AndroidPhone(this.name, this.size);

  final String name;
  final Size size;
}

const List<AndroidPhone> phones = <AndroidPhone>[
  AndroidPhone('Pixel 7, 412x915', Size(412, 915)),
  AndroidPhone('Pixel 4a, 393x851', Size(393, 851)),
  AndroidPhone('common Android phone, 360x800', Size(360, 800)),
  AndroidPhone('small Android phone, 360x640', Size(360, 640)),
  AndroidPhone('narrow old phone, 320x568', Size(320, 568)),
  AndroidPhone('large phone, 480x1000', Size(480, 1000)),
];

/// The bundled font, loaded for real. A widget test otherwise measures every
/// letter as a square of the font size, which makes a 25-character button
/// label about twice as wide as it is on a phone and turns a layout that fits
/// into one that overflows. These tests are about real phones, so they measure
/// the real face.
Future<void> loadAppFont() async {
  final loader = FontLoader(AppTypography.fontFamily);
  for (final weight in <String>['Regular', 'Medium', 'SemiBold', 'Bold']) {
    loader.addFont(
      rootBundle.load('assets/fonts/IBMPlexSansArabic-$weight.ttf'),
    );
  }
  await loader.load();
}

void main() {
  late TestHarness harness;

  setUpAll(loadAppFont);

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
          title: 'Call the bank about the transfer fee',
          notes:
              'Ask about the international transfer fee, and whether the '
              'bank can send it before the end of the week.',
          due: DateTime(2026, 12, 10),
          sortIndex: 2,
        ),
        makeTask(
          id: 'c',
          // Overdue is about the due date: a task that was planned for a past
          // day but is not due yet is late, not overdue.
          title: 'Renew the passport',
          scheduled: DateTime(2026, 12, 1),
          due: DateTime(2026, 12, 3),
          sortIndex: 3,
        ),
      ],
    );
  });

  tearDown(() async {
    await harness.dispose();
  });

  Future<void> pumpAt(
    WidgetTester tester,
    Size size, {
    double textScale = 1,
    double keyboard = 0,
    Locale? locale,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    if (keyboard > 0) {
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
    }
    if (textScale != 1) {
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    }
    addTearDown(tester.view.reset);
    if (locale != null) {
      // Saving the setting is a real file write, which only runAsync lets
      // finish inside a widget test.
      await tester.runAsync(
        () => harness.settings.setLanguage(
          locale.languageCode == 'ar'
              ? AppLanguage.arabic
              : AppLanguage.english,
        ),
      );
    }
    await tester.pumpWidget(harness.app);
    await tester.pumpAndSettle();
  }

  Future<void> openDrawer(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.menu_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(Sidebar), findsOneWidget);
  }

  for (final phone in phones) {
    testWidgets(
      '${phone.name}: the drawer reaches every view, nothing overflows',
      (WidgetTester tester) async {
        await pumpAt(tester, phone.size);

        // The fixed sidebar column does not fit: it is a drawer, with a button
        // a thumb can reach.
        expect(find.byType(Sidebar), findsNothing);
        expect(find.byIcon(Icons.menu_rounded), findsOneWidget);
        expect(find.byType(TaskRow), findsWidgets);
        expect(tester.takeException(), isNull);

        await openDrawer(tester);
        expect(find.byType(SidebarItem), findsNWidgets(5));

        for (var i = 0; i < 5; i++) {
          // The first view is reachable in the drawer that is already open.
          if (i > 0) await openDrawer(tester);
          await tester.tap(find.byType(SidebarItem).at(i));
          await tester.pumpAndSettle();
          expect(find.byType(Sidebar), findsNothing);
          expect(
            tester.takeException(),
            isNull,
            reason: 'a view overflowed at ${phone.name}',
          );
        }
      },
    );
  }

  testWidgets('a task row on a phone is a finger target, not a mouse one', (
    WidgetTester tester,
  ) async {
    await pumpAt(tester, const Size(360, 800));

    final row = find.widgetWithText(TaskRow, 'Review the deck');
    expect(tester.getSize(row).height, greaterThanOrEqualTo(44));

    // The round control answers a tap that lands well off its centre, which is
    // what a thumb does.
    final ring = find.descendant(of: row, matching: find.byType(StatusCircle));
    expect(tester.getSize(ring).shortestSide, greaterThanOrEqualTo(40));

    final menu = find.descendant(
      of: row,
      matching: find.byType(PopupMenuButton<TaskAction>),
    );
    expect(tester.getSize(menu).shortestSide, greaterThanOrEqualTo(40));

    // The quick add field is the main way a task gets made on a phone.
    final quickAdd = find.byType(QuickAddField);
    expect(quickAdd, findsOneWidget);
    expect(tester.getSize(quickAdd).height, greaterThanOrEqualTo(44));
  });

  testWidgets('a 1.3x Android font scale does not break the phone layout', (
    WidgetTester tester,
  ) async {
    await pumpAt(tester, const Size(360, 640), textScale: 1.3);

    expect(find.byIcon(Icons.menu_rounded), findsOneWidget);
    expect(find.widgetWithText(TaskRow, 'Review the deck'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await openDrawer(tester);
    expect(find.byType(SidebarItem), findsNWidgets(5));
    expect(tester.takeException(), isNull);

    // The drawer closes and the list still holds together at that scale.
    await tester.tap(find.byType(SidebarItem).at(1));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('the editor sits above the keyboard on a small phone', (
    WidgetTester tester,
  ) async {
    const size = Size(360, 640);
    const keyboard = 290.0;
    await pumpAt(tester, size, textScale: 1.3);

    // Opening the editor is what raises the keyboard, so that is the order the
    // test follows: tap the task, then let the insets arrive.
    await tester.tap(find.widgetWithText(TaskRow, 'Review the deck'));
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: keyboard);
    await tester.pumpAndSettle();

    final dialog = find
        .descendant(
          of: find.byType(DialogFrame),
          matching: find.byType(Material),
        )
        .first;
    expect(dialog, findsOneWidget);
    expect(
      tester.getRect(dialog).bottom,
      lessThanOrEqualTo(size.height - keyboard),
    );
    expect(tester.getRect(dialog).top, greaterThanOrEqualTo(0));
    expect(find.byType(SingleChildScrollView), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Arabic on a phone mirrors, and quick add still reads Arabic', (
    WidgetTester tester,
  ) async {
    await pumpAt(tester, const Size(360, 800), locale: const Locale('ar'));

    expect(
      Directionality.of(tester.element(find.byType(TaskRow).first)),
      TextDirection.rtl,
    );

    final field = find.descendant(
      of: find.byType(QuickAddField),
      matching: find.byType(TextField),
    );
    await tester.enterText(field, 'اتصل بالبنك بكرة #فلوس !2');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    final added = harness.repo.tasks.firstWhere(
      (Task task) => task.title == 'اتصل بالبنك',
    );
    expect(added.tags, <String>['فلوس']);
    expect(added.priority, TaskPriority.medium);
    expect(added.scheduledDate, DateTime(2026, 12, 9));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the overdue bulk action fits a 360 pixel phone', (
    WidgetTester tester,
  ) async {
    await pumpAt(tester, const Size(360, 800));

    await openDrawer(tester);
    // Overdue is the fourth view in the drawer.
    await tester.tap(find.byType(SidebarItem).at(3));
    await tester.pumpAndSettle();

    expect(find.text('Renew the passport'), findsOneWidget);
    expect(find.byType(OutlinedButton), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byType(OutlinedButton));
    await tester.pumpAndSettle();
    final moved = harness.repo.tasks.firstWhere((Task task) => task.id == 'c');
    expect(moved.dueDate, DateTime(2026, 12, 8));
    expect(tester.takeException(), isNull);
  });

  testWidgets('held sideways, the wide layout still fits a 412 pixel height', (
    WidgetTester tester,
  ) async {
    await pumpAt(tester, const Size(915, 412));

    // Wide enough for the fixed sidebar again, so the desktop shell is back.
    expect(find.byType(Sidebar), findsOneWidget);
    expect(find.byIcon(Icons.menu_rounded), findsNothing);
    expect(find.widgetWithText(TaskRow, 'Review the deck'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('search works at phone width without the keyboard covering it', (
    WidgetTester tester,
  ) async {
    await pumpAt(tester, const Size(360, 800), keyboard: 290);

    final search = find.byType(TextField).first;
    await tester.enterText(search, 'passport');
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TaskRow, 'Renew the passport'), findsOneWidget);
    expect(find.widgetWithText(TaskRow, 'Review the deck'), findsNothing);
    // The header keeps its place above the keyboard rather than scrolling away.
    expect(tester.getRect(search).bottom, lessThanOrEqualTo(800 - 290));
    expect(tester.takeException(), isNull);
  });
}
