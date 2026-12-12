import 'package:flutter_test/flutter_test.dart';

import 'package:todo_tasks/features/auth/presentation/cubit/sign_in_cubit.dart';
import 'package:todo_tasks/features/settings/presentation/cubit/settings_dialog_cubit.dart';
import 'package:todo_tasks/app/shell/presentation/cubit/command_palette_cubit.dart';
import 'package:todo_tasks/app/shell/presentation/cubit/sidebar_add_button_cubit.dart';
import 'package:todo_tasks/app/shell/presentation/cubit/shell_cubit.dart';
import 'package:todo_tasks/app/shell/presentation/cubit/sidebar_item_cubit.dart';
import 'package:todo_tasks/features/tasks/data/models/task_store_models.dart';
import 'package:todo_tasks/features/tasks/domain/quick_add_parser.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/tasks/domain/task_view.dart';
import 'package:todo_tasks/features/tasks/presentation/cubit/day_header_cubit.dart';
import 'package:todo_tasks/features/tasks/presentation/cubit/quick_add_preview_cubit.dart';
import 'package:todo_tasks/features/tasks/presentation/cubit/task_editor_cubit.dart';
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

  group('task editor cubit', () {
    test(
      'a new task starts empty and takes the scheduling the shell passed',
      () {
        final day = DateTime(2026, 12, 12);
        final cubit = TaskEditorCubit.forDraft(initialScheduledDay: day);
        addTearDown(cubit.close);

        expect(cubit.state.scheduled, day);
        expect(cubit.state.due, isNull);
        expect(cubit.state.status, TaskStatus.notStarted);
        expect(cubit.state.priority, TaskPriority.none);
        expect(cubit.state.tags, isEmpty);
        expect(cubit.state.checklist, isEmpty);
        expect(cubit.state.error, isNull);
      },
    );

    test('clearing a date leaves the other date alone', () {
      final cubit = TaskEditorCubit.forDraft(
        initialScheduledDay: DateTime(2026, 12, 12),
      );
      addTearDown(cubit.close);

      cubit.setDue(DateTime(2026, 12, 20));
      cubit.clearScheduled();
      expect(cubit.state.scheduled, isNull);
      expect(cubit.state.due, DateTime(2026, 12, 20));

      cubit.clearDue();
      expect(cubit.state.due, isNull);
    });

    test('status, priority, tags, checklist and the error all land', () {
      final cubit = TaskEditorCubit.forDraft();
      addTearDown(cubit.close);

      cubit.setStatus(TaskStatus.done);
      cubit.setPriority(TaskPriority.high);
      cubit.setTags(<String>['home', 'urgent']);
      cubit.setChecklist(<ChecklistItem>[
        const ChecklistItem(id: 'c1', text: 'milk', done: false),
      ]);
      expect(cubit.state.status, TaskStatus.done);
      expect(cubit.state.priority, TaskPriority.high);
      expect(cubit.state.tags, <String>['home', 'urgent']);
      expect(cubit.state.checklist.length, 1);

      cubit.fail('title required');
      expect(cubit.state.error, 'title required');
      cubit.clearError();
      expect(cubit.state.error, isNull);
      expect(cubit.state.tags.length, 2);
    });

    test('editing an existing task keeps its values', () {
      final task = Task(
        id: 't1',
        title: 'buy milk',
        notes: '',
        status: TaskStatus.inProgress,
        priority: TaskPriority.medium,
        tags: const <String>['home'],
        checklist: const <ChecklistItem>[],
        createdAt: DateTime(2026, 12, 1),
        sortIndex: 1,
        updatedAt: DateTime(2026, 12, 1),
      );
      final cubit = TaskEditorCubit.forDraft(task: task);
      addTearDown(cubit.close);

      expect(cubit.state.status, TaskStatus.inProgress);
      expect(cubit.state.priority, TaskPriority.medium);
      expect(cubit.state.tags, <String>['home']);
    });
  });

  group('shell cubit', () {
    test('holds the view, the search text and the selection', () {
      final cubit = ShellCubit();
      addTearDown(cubit.close);

      expect(cubit.state.view, TaskView.today);
      expect(cubit.state.query, '');
      expect(cubit.state.selectedId, isNull);

      cubit.setView(TaskView.upcoming);
      expect(cubit.state.view, TaskView.upcoming);

      cubit.setQuery('milk');
      expect(cubit.state.query, 'milk');

      cubit.select('task-1');
      expect(cubit.state.selectedId, 'task-1');

      cubit.clearSearch();
      expect(cubit.state.query, '');
      expect(cubit.state.selectedId, 'task-1');

      cubit.select(null);
      expect(cubit.state.selectedId, isNull);
      expect(cubit.state.view, TaskView.upcoming);
    });
  });

  group('sign in cubit', () {
    test('a failed submit stops and shows the message', () {
      final cubit = SignInCubit();
      addTearDown(cubit.close);

      expect(cubit.state.busy, isFalse);
      expect(cubit.state.registering, isFalse);

      cubit.failed('email looks wrong');
      expect(cubit.state.error, 'email looks wrong');
      expect(cubit.state.busy, isFalse);

      cubit.started();
      expect(cubit.state.busy, isTrue);
      expect(cubit.state.error, isNull);

      cubit.stopped('server said no');
      expect(cubit.state.busy, isFalse);
      expect(cubit.state.error, 'server said no');

      cubit.stopped(null);
      expect(cubit.state.error, isNull);
    });

    test(
      'switching mode clears the message and can start in register mode',
      () {
        final cubit = SignInCubit(registering: true);
        addTearDown(cubit.close);

        expect(cubit.state.registering, isTrue);
        cubit.failed('bad');
        cubit.switchedMode();
        expect(cubit.state.registering, isFalse);
        expect(cubit.state.error, isNull);

        cubit.togglePassword();
        expect(cubit.state.showPassword, isTrue);
        cubit.togglePassword();
        expect(cubit.state.showPassword, isFalse);
      },
    );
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
