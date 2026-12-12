import 'package:flutter_test/flutter_test.dart';

import 'package:todo_tasks/app/di/dependency_injection.dart';
import 'package:todo_tasks/features/tasks/presentation/cubit/tasks_cubit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:todo_tasks/app.dart';
import 'package:todo_tasks/features/sync/domain/cloud_config.dart';
import 'package:todo_tasks/features/sync/domain/entities/models.dart';
import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/theme/app_theme.dart';
import 'package:todo_tasks/features/auth/presentation/sign_in_page.dart';

import '../helpers.dart';
import '../cloud/fakes.dart';

/// The screens the cloud adds, in both languages: what they say, and what they
/// refuse to do without a reason.
void main() {
  Widget wrap(Widget child, {Locale locale = const Locale('en')}) {
    return MaterialApp(
      theme: AppTheme.build(
        brightness: Brightness.light,
        arabic: locale.languageCode == 'ar',
      ),
      locale: locale,
      supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: child,
    );
  }

  Future<void> typeCredentials(
    WidgetTester tester, {
    String email = 'ahmed@example.com',
    String password = 'password1',
  }) async {
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), email);
    await tester.enterText(fields.at(1), password);
  }

  testWidgets('the sign-in screen is Arabic, and reads right to left', (
    tester,
  ) async {
    final h = (await tester.runAsync(createCloudHarness))!;
    addTearDown(h.dispose);

    await tester.pumpWidget(
      wrap(
        SignInPage(gateway: h.services.auth, settings: h.settings),
        locale: const Locale('ar'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('سجّل الدخول لمزامنة مهامك'), findsOneWidget);
    expect(find.text('تسجيل الدخول'), findsWidgets);
    expect(find.text('البريد الإلكتروني'), findsOneWidget);
    expect(find.text('كلمة المرور'), findsOneWidget);

    final direction = Directionality.of(
      tester.element(find.byType(SignInPage)),
    );
    expect(direction, TextDirection.rtl);
  });

  testWidgets('a wrong password is answered with the reason', (tester) async {
    final h = (await tester.runAsync(createCloudHarness))!;
    addTearDown(h.dispose);
    h.api.onLogin = (_, _) async => throw const CloudException(
      kind: CloudErrorKind.unauthorized,
      code: 'invalid_credentials',
      message: 'That email or password is not right.',
      status: 401,
    );

    await tester.pumpWidget(
      wrap(SignInPage(gateway: h.services.auth, settings: h.settings)),
    );
    await typeCredentials(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('That email or password is not right.'), findsOneWidget);
  });

  testWidgets('an unknown email is not pretended to be a different problem', (
    tester,
  ) async {
    final h = (await tester.runAsync(createCloudHarness))!;
    addTearDown(h.dispose);
    // The API answers an unknown address and a wrong password the same way, on
    // purpose, so the app must not invent a distinction it cannot know.
    h.api.onLogin = (_, _) async => throw const CloudException(
      kind: CloudErrorKind.unauthorized,
      code: 'invalid_credentials',
      message: 'That email or password is not right.',
      status: 401,
    );

    await tester.pumpWidget(
      wrap(SignInPage(gateway: h.services.auth, settings: h.settings)),
    );
    await typeCredentials(tester, email: 'nobody@example.com');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('That email or password is not right.'), findsOneWidget);
  });

  testWidgets('a short password is refused here, without a round trip', (
    tester,
  ) async {
    final h = (await tester.runAsync(createCloudHarness))!;
    addTearDown(h.dispose);

    await tester.pumpWidget(
      wrap(SignInPage(gateway: h.services.auth, settings: h.settings)),
    );
    await typeCredentials(tester, password: 'short');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();

    expect(
      find.text('A password needs at least 8 characters.'),
      findsOneWidget,
    );
    expect(h.api.calls, isEmpty);
  });

  testWidgets('being offline is said in its own words', (tester) async {
    final h = (await tester.runAsync(createCloudHarness))!;
    addTearDown(h.dispose);
    h.api.onLogin = (_, _) async => throw const CloudException(
      kind: CloudErrorKind.offline,
      code: 'offline',
      message: 'No connection to the server.',
    );

    await tester.pumpWidget(
      wrap(SignInPage(gateway: h.services.auth, settings: h.settings)),
    );
    await typeCredentials(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'No connection. Your tasks are safe on this computer; try again when you are online.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a server fault names the status it got', (tester) async {
    final h = (await tester.runAsync(createCloudHarness))!;
    addTearDown(h.dispose);
    h.api.onLogin = (_, _) async => throw const CloudException(
      kind: CloudErrorKind.server,
      code: 'internal_error',
      message: 'Something went wrong on the server.',
      status: 500,
    );

    await tester.pumpWidget(
      wrap(SignInPage(gateway: h.services.auth, settings: h.settings)),
    );
    await typeCredentials(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();

    expect(
      find.text('The server had a problem (500). Try again in a moment.'),
      findsOneWidget,
    );
  });

  testWidgets('an address the server rejects says why', (tester) async {
    final h = (await tester.runAsync(createCloudHarness))!;
    addTearDown(h.dispose);
    h.api.onLogin = (_, _) async => throw const CloudException(
      kind: CloudErrorKind.badRequest,
      code: 'invalid_email',
      message: 'That email address does not look right.',
      status: 400,
    );

    await tester.pumpWidget(
      wrap(SignInPage(gateway: h.services.auth, settings: h.settings)),
    );
    await typeCredentials(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();

    expect(
      find.text('The server did not accept that email address.'),
      findsOneWidget,
    );
  });

  testWidgets('creating an account switches the form and its words', (
    tester,
  ) async {
    final h = (await tester.runAsync(createCloudHarness))!;
    addTearDown(h.dispose);

    await tester.pumpWidget(
      wrap(SignInPage(gateway: h.services.auth, settings: h.settings)),
    );
    await tester.tap(find.text('No account yet? Create one'));
    await tester.pumpAndSettle();

    expect(find.text('Create an account'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Create account'), findsOneWidget);
  });

  testWidgets('a successful sign-in closes the screen', (tester) async {
    final h = (await tester.runAsync(createCloudHarness))!;
    addTearDown(h.dispose);
    h.api.onLogin = (_, _) async => authResult();

    await tester.pumpWidget(
      wrap(
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<bool>(
                    builder: (_) => SignInPage(
                      gateway: h.services.auth,
                      settings: h.settings,
                    ),
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await typeCredentials(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    // Signing in starts a first sync, which reads and writes files. Inside the
    // fake clock that IO only finishes when the test steps out of it, so give
    // it real time instead of waiting for frames that will never settle.
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(h.session.isSignedIn, isTrue);
    expect(find.byType(SignInPage), findsNothing);
    expect(find.text('Open'), findsOneWidget);
  });

  testWidgets('the sidebar offers a sign-in when nobody is signed in', (
    tester,
  ) async {
    final h = (await tester.runAsync(createCloudHarness))!;
    addTearDown(h.dispose);

    await tester.pumpWidget(
      TodoTasksApp(
        dependencies: AppDependencies(
          repository: h.repo,
          settings: h.settings,
          files: FakeFileDialogs(),
          clock: h.clock,
          cloud: h.services,
          createTasksCubit: () => TasksCubit(h.repo),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.widgetWithText(OutlinedButton, 'Sign in'), findsOneWidget);
  });

  testWidgets('the sidebar shows the account and how the last sync went', (
    tester,
  ) async {
    final h = (await tester.runAsync(
      () => createCloudHarness(signedIn: storedSession()),
    ))!;
    addTearDown(h.dispose);

    await tester.pumpWidget(
      TodoTasksApp(
        dependencies: AppDependencies(
          repository: h.repo,
          settings: h.settings,
          files: FakeFileDialogs(),
          clock: h.clock,
          cloud: h.services,
          createTasksCubit: () => TasksCubit(h.repo),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ahmed@example.com'), findsOneWidget);
    expect(find.text('Not synced yet'), findsOneWidget);
  });

  testWidgets('signing out says what it will remove before it does it', (
    tester,
  ) async {
    final h = (await tester.runAsync(
      () => createCloudHarness(signedIn: storedSession()),
    ))!;
    addTearDown(h.dispose);

    await tester.pumpWidget(
      TodoTasksApp(
        dependencies: AppDependencies(
          repository: h.repo,
          settings: h.settings,
          files: FakeFileDialogs(),
          clock: h.clock,
          cloud: h.services,
          createTasksCubit: () => TasksCubit(h.repo),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Sign out').first);
    // The dialog fades in over 150ms; pumpAndSettle would wait on the sync
    // status animations underneath it forever.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Sign out?'), findsOneWidget);
    expect(
      find.text(
        'This removes the tasks stored on this computer for ahmed@example.com, '
        'and the saved sign-in. Your tasks stay in your account and come back '
        'when you sign in again.',
      ),
      findsOneWidget,
    );

    // Cancelling changes nothing.
    await tester.tap(find.text('Cancel'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(h.session.isSignedIn, isTrue);
  });

  testWidgets('the offline state is visible in the sidebar, with its reason', (
    tester,
  ) async {
    final h = (await tester.runAsync(
      () => createCloudHarness(signedIn: storedSession()),
    ))!;
    addTearDown(h.dispose);
    h.api.onPull = (cursor) async => throw const CloudException(
      kind: CloudErrorKind.offline,
      code: 'offline',
      message: 'No connection to the server.',
    );

    await tester.pumpWidget(
      TodoTasksApp(
        dependencies: AppDependencies(
          repository: h.repo,
          settings: h.settings,
          files: FakeFileDialogs(),
          clock: h.clock,
          cloud: h.services,
          createTasksCubit: () => TasksCubit(h.repo),
        ),
      ),
    );
    await tester.runAsync(() => h.sync.syncNow());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Offline'), findsOneWidget);
    expect(
      find.byTooltip(
        'No connection. Your tasks are safe on this computer; try again when you are online.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a fresh install goes straight to sign-in, with no setup step', (
    tester,
  ) async {
    // No Worker address stored at all: what a brand new install looks like.
    final h = (await tester.runAsync(() => createCloudHarness(workerUrl: '')))!;
    addTearDown(h.dispose);

    expect(h.settings.workerUrl, CloudConfig.defaultWorkerUrl);
    expect(h.settings.hasWorkerUrl, isTrue);

    await tester.pumpWidget(
      wrap(SignInPage(gateway: h.services.auth, settings: h.settings)),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Set the Worker address first, in Settings.'),
      findsNothing,
    );
    expect(find.widgetWithText(FilledButton, 'Sign in'), findsOneWidget);
  });
}
