import 'package:flutter_test/flutter_test.dart';

import 'package:todo_tasks/features/settings/presentation/cubit/settings_dialog_cubit.dart';
import 'package:todo_tasks/features/shell/presentation/cubit/command_palette_cubit.dart';
import 'package:todo_tasks/features/shell/presentation/cubit/sidebar_add_button_cubit.dart';
import 'package:todo_tasks/features/shell/presentation/cubit/sidebar_item_cubit.dart';
import 'package:todo_tasks/features/tasks/data/task_store_models.dart';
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

  group('command palette cubit', () {
    test('walks the list and wraps at both ends', () {
      final cubit = CommandPaletteCubit();
      addTearDown(cubit.close);

      expect(cubit.state, 0);
      cubit.down(3);
      expect(cubit.state, 1);
      cubit.up(3);
      expect(cubit.state, 0);
      cubit.up(3);
      expect(cubit.state, 2);
      cubit.select(1);
      expect(cubit.state, 1);
      cubit.reset();
      expect(cubit.state, 0);
    });

    test('stays at zero when there is nothing to walk', () {
      final cubit = CommandPaletteCubit();
      addTearDown(cubit.close);

      cubit.down(0);
      expect(cubit.state, 0);
      cubit.up(0);
      expect(cubit.state, 0);
    });
  });

  group('settings dialog cubit', () {
    test('keeps the backup list while the url field changes state', () {
      final cubit = SettingsDialogCubit();
      addTearDown(cubit.close);
      final backups = <BackupInfo>[
        BackupInfo(
          path: '/tmp/a.json',
          createdAt: DateTime(2026, 12, 11),
          taskCount: 3,
          sizeBytes: 512,
        ),
      ];

      expect(cubit.state.backups, isEmpty);
      cubit.backupsLoaded(backups);
      expect(cubit.state.backups.length, 1);

      cubit.urlRejected('bad url');
      expect(cubit.state.urlError, 'bad url');
      expect(cubit.state.urlSaved, isFalse);
      expect(cubit.state.backups.length, 1);

      cubit.urlAccepted();
      expect(cubit.state.urlError, isNull);
      expect(cubit.state.urlSaved, isTrue);

      cubit.urlCleared();
      expect(cubit.state.urlSaved, isFalse);
      expect(cubit.state.backups.length, 1);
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
