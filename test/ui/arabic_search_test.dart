import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:todo_tasks/ui/widgets/task_row.dart';

import '../helpers.dart';

void main() {
  testWidgets('the search finds Arabic however it is written', (tester) async {
    final harness = await createHarness();
    addTearDown(harness.dispose);
    await harness.repo.add(title: 'مراجعة التقرير المالي');

    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(harness.app);
    await tester.pumpAndSettle();

    // Typed without the hamza and without diacritics.
    await tester.enterText(find.byType(TextField).first, 'التقرير المالي');
    await tester.pumpAndSettle();

    expect(
      find.widgetWithText(TaskRow, 'مراجعة التقرير المالي'),
      findsOneWidget,
    );
  });
}
