import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/theme/app_theme.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/day_header.dart';

void main() {
  Future<void> pumpHeader(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(brightness: Brightness.light, arabic: false),
        locale: const Locale('en'),
        supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
        localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: Scaffold(body: Column(children: <Widget>[child])),
      ),
    );
  }

  testWidgets('the heading shows its label and how many tasks are under it', (
    tester,
  ) async {
    await pumpHeader(tester, const DayHeader(label: 'Tomorrow', count: 4));
    expect(find.text('Tomorrow'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
  });

  testWidgets('a heading with nowhere to drop is not a drop target', (
    tester,
  ) async {
    await pumpHeader(tester, const DayHeader(label: 'Tomorrow', count: 1));
    expect(find.byType(DragTarget<String>), findsNothing);
  });

  testWidgets('a heading that accepts drops hands the task id over', (
    tester,
  ) async {
    String? dropped;
    await pumpHeader(
      tester,
      Column(
        children: <Widget>[
          Draggable<String>(
            data: 'task-7',
            feedback: const Material(child: Text('dragging')),
            child: const Text('drag me'),
          ),
          DayHeader(
            label: 'Tomorrow',
            count: 1,
            showDropHint: true,
            onAcceptDrop: (id) => dropped = id,
          ),
        ],
      ),
    );

    final gesture = await tester.startGesture(
      tester.getCenter(find.text('drag me')),
    );
    await tester.pump();
    await gesture.moveTo(tester.getCenter(find.byType(DayHeader)));
    await tester.pump();
    expect(
      find.byIcon(Icons.move_to_inbox_outlined),
      findsOneWidget,
      reason: 'the hint appears while a task is over the day',
    );

    await gesture.up();
    await tester.pumpAndSettle();
    expect(dropped, 'task-7');
    expect(find.byIcon(Icons.move_to_inbox_outlined), findsNothing);
  });

  testWidgets('a heading without the hint says nothing while hovering', (
    tester,
  ) async {
    await pumpHeader(
      tester,
      Column(
        children: <Widget>[
          Draggable<String>(
            data: 'task-7',
            feedback: const Material(child: Text('dragging')),
            child: const Text('drag me'),
          ),
          DayHeader(label: 'Tomorrow', count: 1, onAcceptDrop: (_) {}),
        ],
      ),
    );

    final gesture = await tester.startGesture(
      tester.getCenter(find.text('drag me')),
    );
    await tester.pump();
    await gesture.moveTo(tester.getCenter(find.byType(DayHeader)));
    await tester.pump();
    expect(find.byIcon(Icons.move_to_inbox_outlined), findsNothing);
    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('leaving the day drops the hover state', (tester) async {
    await pumpHeader(
      tester,
      Column(
        children: <Widget>[
          Draggable<String>(
            data: 'task-7',
            feedback: const Material(child: Text('dragging')),
            child: const Text('drag me'),
          ),
          DayHeader(
            label: 'Tomorrow',
            count: 1,
            showDropHint: true,
            onAcceptDrop: (_) {},
          ),
          const SizedBox(height: 200),
        ],
      ),
    );

    final gesture = await tester.startGesture(
      tester.getCenter(find.text('drag me')),
    );
    await tester.pump();
    await gesture.moveTo(tester.getCenter(find.byType(DayHeader)));
    await tester.pump();
    expect(find.byIcon(Icons.move_to_inbox_outlined), findsOneWidget);
    await gesture.moveTo(const Offset(20, 600));
    await tester.pump();
    expect(find.byIcon(Icons.move_to_inbox_outlined), findsNothing);
    await gesture.up();
    await tester.pumpAndSettle();
  });
}
