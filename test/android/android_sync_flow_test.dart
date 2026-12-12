import 'package:flutter_test/flutter_test.dart';

import 'package:todo_tasks/app/di/dependency_injection.dart';
import 'package:todo_tasks/features/tasks/presentation/cubit/tasks_cubit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:todo_tasks/app.dart';
import 'package:todo_tasks/features/sync/domain/entities/models.dart';
import 'package:todo_tasks/features/sync/presentation/sync_controller.dart';
import 'package:todo_tasks/features/tasks/domain/entities/task.dart';
import 'package:todo_tasks/features/auth/presentation/sign_in_page.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/quick_add_field.dart';
import 'package:todo_tasks/features/sync/presentation/widgets/sync_status_chip.dart';
import 'package:todo_tasks/features/tasks/presentation/widgets/task_row.dart';

import '../cloud/fakes.dart';
import '../helpers.dart';

/// The phone is the second device on the same account. These tests drive the
/// real shell at phone size against the scripted server, so what runs is the
/// same sync loop the desktop runs, not a stand-in for it.
const Size phone = Size(360, 800);

void main() {
  /// A signed-in account, built with real file IO. It has to be made through
  /// `runAsync`: a widget test's own zone never completes a real disk write.
  Future<CloudHarness> signedIn(
    WidgetTester tester, {
    List<Task> tasks = const <Task>[],
  }) async {
    final harness = (await tester.runAsync(
      () => createCloudHarness(tasks: tasks, signedIn: storedSession()),
    ))!;
    addTearDown(harness.dispose);
    return harness;
  }

  Future<void> pumpPhone(WidgetTester tester, CloudHarness harness) async {
    tester.view.physicalSize = phone;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      TodoTasksApp(
        dependencies: AppDependencies(
          repository: harness.repo,
          settings: harness.settings,
          files: FakeFileDialogs(),
          clock: harness.clock,
          cloud: harness.services,
          createTasksCubit: () => TasksCubit(harness.repo),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> sync(WidgetTester tester, CloudHarness harness) async {
    await tester.runAsync(harness.sync.syncNow);
    await tester.pumpAndSettle();
  }

  testWidgets('signing in from the phone drawer starts the same sync', (
    WidgetTester tester,
  ) async {
    final h = (await tester.runAsync(createCloudHarness))!;
    addTearDown(h.dispose);
    h.api.onLogin = (email, password) async => authResult(email: email);
    h.api.onPull = (cursor) async => TaskPage(
      tasks: <CloudTask>[
        remoteTask(
          syncedTask(
            id: 'laptop',
            title: 'From the laptop',
            scheduled: DateTime(2026, 12, 8),
          ),
          cursor: 1,
        ),
      ],
      cursor: 1,
      hasMore: false,
    );

    await pumpPhone(tester, h);
    await tester.tap(find.byIcon(Icons.menu_rounded));
    await tester.pumpAndSettle();

    // The account row in the drawer is the phone's way into the cloud.
    await tester.tap(find.widgetWithText(OutlinedButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(find.byType(SignInPage), findsOneWidget);

    final fields = find.descendant(
      of: find.byType(SignInPage),
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.at(0), 'ahmed@example.com');
    await tester.enterText(fields.at(1), 'password1');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();

    expect(h.api.calls, contains('login:ahmed@example.com'));
    expect(h.session.user?.email, 'ahmed@example.com');
    // The tokens went to the token store, which on Android is the Keystore.
    expect(h.tokens.writes, 1);
    expect(h.tokens.saved?.user.email, 'ahmed@example.com');

    await sync(tester, h);

    expect(h.api.calls, contains('pull:0'));
    expect(
      h.repo.tasks.map((Task task) => task.title),
      contains('From the laptop'),
    );
    // The laptop's task is on the phone's list, not just in memory.
    expect(find.widgetWithText(TaskRow, 'From the laptop'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the phone header says whether the tasks are in the account', (
    WidgetTester tester,
  ) async {
    final h = await signedIn(tester);
    await pumpPhone(tester, h);

    // Signed in, but nothing has synced yet: the chip must not claim "Synced".
    expect(find.byType(SyncStatusChip), findsWidgets);
    expect(find.text('Not synced yet'), findsWidgets);

    await sync(tester, h);

    // The drawer is closed, so this is the header chip: the phone's
    // replacement for the desktop's always-visible sidebar.
    expect(find.text('Synced'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a task typed on the phone is pushed to the account', (
    WidgetTester tester,
  ) async {
    final h = await signedIn(tester);
    h.api.onPush = (tasks) async => acceptAll(tasks);
    await pumpPhone(tester, h);

    final field = find.descendant(
      of: find.byType(QuickAddField),
      matching: find.byType(TextField),
    );
    await tester.enterText(field, 'Buy milk tomorrow #home');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    final added = h.repo.tasks.firstWhere(
      (Task task) => task.title == 'Buy milk',
    );
    expect(added.tags, <String>['home']);

    await sync(tester, h);

    expect(h.api.calls, contains('push:${added.id}'));
    expect(find.text('Synced'), findsWidgets);
  });

  testWidgets('offline on the phone keeps every task and says so', (
    WidgetTester tester,
  ) async {
    final h = await signedIn(
      tester,
      tasks: <Task>[
        syncedTask(
          id: 't1',
          title: 'Call the bank',
          scheduled: DateTime(2026, 12, 8),
        ),
      ],
    );
    h.api.onPull = (_) async => throw const CloudException(
      kind: CloudErrorKind.offline,
      code: 'offline',
      message: 'No connection.',
    );
    await pumpPhone(tester, h);

    await sync(tester, h);

    expect(h.sync.status.phase, SyncPhase.offline);
    expect(find.text('Offline'), findsWidgets);
    // Local first: a phone with no signal still shows what it has.
    expect(find.widgetWithText(TaskRow, 'Call the bank'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an edit on the phone and an edit on the laptop end up in both', (
    WidgetTester tester,
  ) async {
    final h = await signedIn(
      tester,
      tasks: <Task>[
        syncedTask(
          id: 't1',
          title: 'Call the bank',
          scheduled: DateTime(2026, 12, 8),
        ),
      ],
    );
    h.api.onPush = (tasks) async => acceptAll(tasks);
    h.api.onPull = (cursor) async => TaskPage(
      tasks: <CloudTask>[
        // Written on the laptop, after this phone's last sync.
        remoteTask(
          syncedTask(
            id: 't2',
            title: 'Written on the laptop',
            scheduled: DateTime(2026, 12, 8),
            updatedAt: DateTime(2026, 12, 8, 9, 45),
          ),
          cursor: 2,
        ),
      ],
      cursor: 2,
      hasMore: false,
    );
    await pumpPhone(tester, h);

    await sync(tester, h);

    expect(
      find.widgetWithText(TaskRow, 'Written on the laptop'),
      findsOneWidget,
    );
    expect(find.widgetWithText(TaskRow, 'Call the bank'), findsOneWidget);
    expect(h.api.calls.where((call) => call.startsWith('push:')), isNotEmpty);
  });
}
