import 'package:flutter_test/flutter_test.dart';

import 'package:todo_tasks/features/shell/presentation/cubit/sidebar_add_button_cubit.dart';
import 'package:todo_tasks/features/shell/presentation/cubit/sidebar_item_cubit.dart';
import 'package:todo_tasks/features/tasks/domain/quick_add_parser.dart';
import 'package:todo_tasks/features/tasks/presentation/cubit/day_header_cubit.dart';
import 'package:todo_tasks/features/tasks/presentation/cubit/quick_add_preview_cubit.dart';
import 'package:todo_tasks/features/tasks/presentation/cubit/task_row_cubit.dart';

void main() {
  group('hover cubits', () {
    test('day header cubit starts calm and follows the pointer', () {
      final cubit = DayHeaderCubit();
      addTearDown(cubit.close);

      expect(cubit.state, isFalse);
      cubit.enter();
      expect(cubit.state, isTrue);
      cubit.leave();
      expect(cubit.state, isFalse);
    });

    test('sidebar item cubit starts calm and follows the pointer', () {
      final cubit = SidebarItemCubit();
      addTearDown(cubit.close);

      expect(cubit.state, isFalse);
      cubit.enter();
      expect(cubit.state, isTrue);
      cubit.leave();
      expect(cubit.state, isFalse);
    });

    test('task row cubit starts calm and follows the pointer', () {
      final cubit = TaskRowCubit();
      addTearDown(cubit.close);

      expect(cubit.state, isFalse);
      cubit.enter();
      expect(cubit.state, isTrue);
      cubit.leave();
      expect(cubit.state, isFalse);
    });
  });

  group('sidebar add button cubit', () {
    test('tracks hover and press without losing the other', () {
      final cubit = SidebarAddButtonCubit();
      addTearDown(cubit.close);

      expect(cubit.state.hovering, isFalse);
      expect(cubit.state.pressed, isFalse);

      cubit.enter();
      cubit.press(true);
      expect(cubit.state.hovering, isTrue);
      expect(cubit.state.pressed, isTrue);

      cubit.press(false);
      cubit.leave();
      expect(cubit.state.hovering, isFalse);
      expect(cubit.state.pressed, isFalse);
    });
  });

  group('quick add preview cubit', () {
    test('holds the parsed result and clears back to nothing', () {
      final cubit = QuickAddPreviewCubit();
      addTearDown(cubit.close);
      const parser = QuickAddParser();

      expect(cubit.state, isNull);
      cubit.show(parser.parse('buy milk', now: DateTime(2026, 12, 11)));
      expect(cubit.state, isNotNull);
      expect(cubit.state!.title, contains('milk'));
      cubit.clear();
      expect(cubit.state, isNull);
    });

    test('clearing an empty preview emits nothing', () {
      final cubit = QuickAddPreviewCubit();
      addTearDown(cubit.close);

      final seen = <QuickAddResult?>[];
      final sub = cubit.stream.listen(seen.add);
      addTearDown(sub.cancel);

      cubit.clear();
      expect(seen, isEmpty);
    });
  });
}
