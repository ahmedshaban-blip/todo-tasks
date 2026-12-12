import 'package:flutter_test/flutter_test.dart';

import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/domain/quick_add_parser.dart';
import 'package:todo_tasks/features/tasks/domain/usecases/quick_add_task.dart';

import '../helpers.dart';

void main() {
  late TestHarness harness;

  setUp(() async {
    harness = await createHarness();
  });

  tearDown(() async {
    await harness.dispose();
  });

  test('a line with no date lands on the day the screen is showing', () async {
    final task = await QuickAddTask(harness.repo)(
      const QuickAddResult(title: 'Call the bank'),
      defaultScheduledDay: DateTime(2026, 12, 8),
    );

    expect(task, isNotNull);
    expect(task!.scheduledDate, DateTime(2026, 12, 8));
    expect(task.title, 'Call the bank');
  });

  test('a date in the line wins over the day on screen', () async {
    final task = await QuickAddTask(harness.repo)(
      const QuickAddResult(
        title: 'Pay the bill',
        dueDate: null,
        scheduledDate: null,
      ),
      defaultScheduledDay: DateTime(2026, 12, 8),
    );
    expect(task!.scheduledDate, DateTime(2026, 12, 8));

    final parsed = const QuickAddParser().parse(
      'pay the bill tomorrow',
      now: DateTime(2026, 12, 8),
    );
    final withDate = await QuickAddTask(harness.repo)(
      parsed,
      defaultScheduledDay: DateTime(2026, 1, 1),
    );
    expect(withDate!.scheduledDate, DateTime(2026, 12, 9));
  });

  test('an empty line adds nothing', () async {
    final before = harness.repo.tasks.length;

    final task = await QuickAddTask(harness.repo)(
      const QuickAddResult(title: '   '),
      defaultScheduledDay: DateTime(2026, 12, 8),
    );

    expect(task, isNull);
    expect(harness.repo.tasks, hasLength(before));
  });

  test('the priority and tags the parser read are kept', () async {
    final parsed = const QuickAddParser().parse(
      'pay the bill #money !2',
      now: DateTime(2026, 12, 8),
    );
    final task = await QuickAddTask(harness.repo)(
      parsed,
      defaultScheduledDay: DateTime(2026, 12, 8),
    );

    expect(task!.priority, TaskPriority.medium);
    expect(task.tags, contains('money'));
  });
}
