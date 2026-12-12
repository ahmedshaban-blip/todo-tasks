import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/theme/app_theme.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/status_circle.dart';

import '../helpers.dart';

import 'package:todo_tasks/theme/extensions/app_theme_extension.dart';

void main() {
  Future<void> pumpCircle(
    WidgetTester tester, {
    required Task task,
    bool isOverdue = false,
    double? hitSize,
    VoidCallback? onTap,
  }) async {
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
          body: Center(
            child: StatusCircle(
              task: task,
              isOverdue: isOverdue,
              hitSize: hitSize,
              onTap: onTap ?? () {},
            ),
          ),
        ),
      ),
    );
  }

  BoxDecoration decorationOf(WidgetTester tester) {
    final box = tester.widget<AnimatedContainer>(
      find.descendant(
        of: find.byType(StatusCircle),
        matching: find.byType(AnimatedContainer),
      ),
    );
    return box.decoration! as BoxDecoration;
  }

  Color borderColor(WidgetTester tester) =>
      (decorationOf(tester).border! as Border).top.color;

  testWidgets('a done task shows a tick in the success colour', (tester) async {
    await pumpCircle(tester, task: makeTask(status: TaskStatus.done));
    expect(find.byIcon(Icons.check), findsOneWidget);
    final context = tester.element(find.byType(StatusCircle));
    expect(borderColor(tester), context.colors.success);
    expect(decorationOf(tester).color, context.colors.success);
  });

  testWidgets('a cancelled task shows a cross in the muted colour', (
    tester,
  ) async {
    await pumpCircle(tester, task: makeTask(status: TaskStatus.cancelled));
    expect(find.byIcon(Icons.close), findsOneWidget);
    final context = tester.element(find.byType(StatusCircle));
    expect(borderColor(tester), context.colors.textMuted);
  });

  testWidgets('a task in progress shows a filled dot, not a mark', (
    tester,
  ) async {
    await pumpCircle(tester, task: makeTask(status: TaskStatus.inProgress));
    expect(find.byIcon(Icons.check), findsNothing);
    expect(find.byIcon(Icons.close), findsNothing);
    final context = tester.element(find.byType(StatusCircle));
    expect(borderColor(tester), context.colors.warning);
    final circles = tester
        .widgetList<Container>(
          find.descendant(
            of: find.byType(StatusCircle),
            matching: find.byType(Container),
          ),
        )
        .map((c) => (c.decoration as BoxDecoration?)?.color)
        .whereType<Color>()
        .toList();
    expect(
      circles,
      contains(context.colors.warning),
      reason: 'the dot itself is the solid warning colour',
    );
    expect(
      circles.any((c) => c.a == 0.14),
      isTrue,
      reason: 'the ring fill is the same colour, mostly transparent',
    );
  });

  testWidgets('an untouched task is an empty ring', (tester) async {
    await pumpCircle(tester, task: makeTask());
    expect(find.byIcon(Icons.check), findsNothing);
    expect(find.byIcon(Icons.close), findsNothing);
    final context = tester.element(find.byType(StatusCircle));
    expect(borderColor(tester), context.colors.borderStrong);
    expect(decorationOf(tester).color, Colors.transparent);
  });

  testWidgets('an overdue task gets the error ring instead', (tester) async {
    await pumpCircle(tester, task: makeTask(), isOverdue: true);
    final context = tester.element(find.byType(StatusCircle));
    expect(borderColor(tester), context.colors.error);
  });

  testWidgets('a finished task keeps its own colour when it is overdue', (
    tester,
  ) async {
    await pumpCircle(
      tester,
      task: makeTask(status: TaskStatus.done),
      isOverdue: true,
    );
    final context = tester.element(find.byType(StatusCircle));
    expect(borderColor(tester), context.colors.success);
  });

  testWidgets('tapping the circle reports it', (tester) async {
    var taps = 0;
    await pumpCircle(tester, task: makeTask(), onTap: () => taps++);
    await tester.tap(find.byType(StatusCircle));
    expect(taps, 1);
  });

  testWidgets('a phone-sized hit area is honoured', (tester) async {
    await pumpCircle(tester, task: makeTask(), hitSize: 44);
    final box = tester.widget<SizedBox>(
      find
          .descendant(
            of: find.byType(StatusCircle),
            matching: find.byType(SizedBox),
          )
          .first,
    );
    expect(box.width, 44);
    expect(box.height, 44);
  });

  testWidgets('without a hit area the ring has a small margin', (tester) async {
    await pumpCircle(tester, task: makeTask());
    final box = tester.widget<SizedBox>(
      find
          .descendant(
            of: find.byType(StatusCircle),
            matching: find.byType(SizedBox),
          )
          .first,
    );
    expect(box.width, 30);
  });

  testWidgets('the circle carries the toggle tooltip', (tester) async {
    await pumpCircle(tester, task: makeTask());
    final tooltip = tester.widget<Tooltip>(
      find.descendant(
        of: find.byType(StatusCircle),
        matching: find.byType(Tooltip),
      ),
    );
    final context = tester.element(find.byType(StatusCircle));
    expect(tooltip.message, context.l10n.tooltipToggleDone);
  });
}
