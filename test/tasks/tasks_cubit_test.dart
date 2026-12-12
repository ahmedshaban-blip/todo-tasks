import 'package:flutter_test/flutter_test.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/presentation/cubit/tasks_cubit.dart';
import 'package:todo_tasks/features/tasks/presentation/cubit/tasks_cubit_edits.dart';
import 'package:todo_tasks/features/tasks/presentation/cubit/tasks_state.dart';

import '../helpers.dart';

void main() {
  late TestHarness harness;
  late TasksCubit cubit;

  setUp(() async {
    harness = await createHarness(
      tasks: <Task>[
        makeTask(id: 'a', title: 'أول مهمة', scheduled: DateTime(2026, 12, 8)),
        makeTask(id: 'b', title: 'second', status: TaskStatus.done),
      ],
    );
    cubit = TasksCubit(harness.repo);
  });

  tearDown(() async {
    await cubit.close();
    await harness.dispose();
  });

  test('the first state is the list as it stands', () {
    final state = cubit.state;
    expect(state, isA<TasksReady>());
    final ready = state as TasksReady;
    expect(ready.tasks.map((task) => task.id), <String>['a', 'b']);
    expect(ready.today, DateTime(2026, 12, 8));
    expect(ready.canUndo, isFalse);
    expect(ready.counts, isNotNull);
  });

  test('the reads come from the state', () {
    expect(cubit.tasks.length, 2);
    expect(cubit.byId('b')?.title, 'second');
    expect(cubit.byId('missing'), isNull);
    expect(cubit.canUndo, isFalse);
    expect(cubit.today, DateTime(2026, 12, 8));
  });

  test('an edit reaches the state through the repository', () async {
    await cubit.toggleDone('a');
    expect(cubit.byId('a')?.status, TaskStatus.done);
    expect(cubit.canUndo, isTrue, reason: 'an edit is undoable');

    await cubit.undo();
    expect(cubit.byId('a')?.status, TaskStatus.notStarted);
  });

  test('adding a task puts it in the next state', () async {
    final added = await cubit.add(title: '  من الكيوبت  ');
    expect(added.title, 'من الكيوبت');
    expect(cubit.tasks.length, 3);
    expect(cubit.tasks.last.id, added.id);
  });

  test('every change emits once', () async {
    final states = <TasksState>[];
    final sub = cubit.stream.listen(states.add);
    await cubit.archive('b');
    await cubit.delete('b');
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();
    expect(states.length, 2);
    expect(states.every((state) => state is TasksReady), isTrue);
  });

  test('closing the cubit stops it listening to the repository', () async {
    final fresh = TasksCubit(harness.repo);
    await fresh.close();
    await harness.repo.add(title: 'after close');
    expect(fresh.isClosed, isTrue);
  });
}
