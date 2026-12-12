import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/domain/task_queries.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/task_row.dart';

import '../helpers.dart';

void main() {
  late TestHarness harness;
  late Task saved;

  setUp(() async {
    harness = await createHarness(
      tasks: <Task>[
        makeTask(
          id: 'arabic-task',
          title: 'مراجعة التقرير المالي',
          notes: 'النسخة الأولى من الحسابات',
          scheduled: DateTime(2026, 12, 8),
        ),
      ],
    );
    saved = harness.repo.tasks.single;
  });

  tearDown(() async {
    await harness.dispose();
  });

  testWidgets('the search finds Arabic however it is written', (tester) async {
    // The rule itself, with no widget in the way: diacritics, alef forms, ta
    // marbuta and ya are all ignored.
    for (final query in <String>[
      'التقرير المالي',
      'التّقريرُ المالي',
      'التقرير المالى',
      'مراجعه',
      'مراجعة',
    ]) {
      expect(
        TaskQueries.search(harness.repo.tasks, query),
        contains(saved),
        reason: 'searching for "$query"',
      );
    }

    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(harness.app);

    // Bounded pumps, never pumpAndSettle: this test has to finish on every
    // machine, and a settle loop waits for every animation a platform decides
    // to keep running.
    await tester.pump(const Duration(milliseconds: 400));

    // The same search through the box, typed with diacritics the title does
    // not have.
    await tester.enterText(find.byType(TextField).first, 'التّقريرُ المالي');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(
      find.widgetWithText(TaskRow, 'مراجعة التقرير المالي'),
      findsOneWidget,
    );
    expect(find.byType(TaskRow), findsOneWidget);
  });
}
