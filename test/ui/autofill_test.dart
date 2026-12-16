import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/localization/l10n.dart';
import 'package:todo_tasks/features/auth/presentation/sign_in_page.dart';
import 'package:todo_tasks/features/sync/domain/entities/models.dart';
import 'package:todo_tasks/theme/app_theme.dart';

import '../cloud/fakes.dart';

/// What the sign-in form tells Android's autofill service, which is what makes
/// Google Password Manager and Samsung Pass offer and save credentials.
void main() {
  Widget wrap(Widget child) => MaterialApp(
    theme: AppTheme.build(brightness: Brightness.light, arabic: false),
    supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
    localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    home: child,
  );

  List<String> hintsOf(WidgetTester tester, int index) =>
      tester.widgetList<TextField>(find.byType(TextField)).elementAt(index)
          .autofillHints
          ?.toList() ??
      const <String>[];

  testWidgets('signing in names the fields the way the platform expects', (
    tester,
  ) async {
    final h = (await tester.runAsync(createCloudHarness))!;
    addTearDown(h.dispose);

    await tester.pumpWidget(
      wrap(SignInPage(gateway: h.services.auth, settings: h.settings)),
    );
    await tester.pumpAndSettle();

    expect(hintsOf(tester, 0), contains(AutofillHints.username));
    expect(hintsOf(tester, 0), contains(AutofillHints.email));
    expect(hintsOf(tester, 1), <String>[AutofillHints.password]);
    expect(find.byType(AutofillGroup), findsOneWidget);
  });

  testWidgets('registering names the password as a new one', (tester) async {
    final h = (await tester.runAsync(createCloudHarness))!;
    addTearDown(h.dispose);

    await tester.pumpWidget(
      wrap(
        SignInPage(
          gateway: h.services.auth,
          settings: h.settings,
          startWithRegistration: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(hintsOf(tester, 1), <String>[AutofillHints.newPassword]);
    expect(find.byType(AutofillGroup), findsOneWidget);
  });

  testWidgets('a finished sign-in finishes the autofill context', (
    tester,
  ) async {
    final h = (await tester.runAsync(createCloudHarness))!;
    addTearDown(h.dispose);
    h.api.onLogin = (_, _) async => authResult();

    await tester.pumpWidget(
      wrap(SignInPage(gateway: h.services.auth, settings: h.settings)),
    );
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'ahmed@example.com');
    await tester.enterText(fields.at(1), 'password1');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();

    final finished = tester.testTextInput.log.where(
      (call) => call.method == 'TextInput.finishAutofillContext',
    );
    expect(finished, isNotEmpty);
  });

  testWidgets('a failed sign-in does not finish the context', (tester) async {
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
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'ahmed@example.com');
    await tester.enterText(fields.at(1), 'password1');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();

    // Offering to save a password the server just refused is how a password
    // manager gets filled with a wrong password.
    expect(
      tester.testTextInput.log.where(
        (call) => call.method == 'TextInput.finishAutofillContext',
      ),
      isEmpty,
    );
  });

  testWidgets('a finished registration finishes the context too', (tester) async {
    final h = (await tester.runAsync(createCloudHarness))!;
    addTearDown(h.dispose);
    h.api.onRegister = (_, _) async => authResult();

    await tester.pumpWidget(
      wrap(
        SignInPage(
          gateway: h.services.auth,
          settings: h.settings,
          startWithRegistration: true,
        ),
      ),
    );
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'ahmed@example.com');
    await tester.enterText(fields.at(1), 'password1');
    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pumpAndSettle();

    expect(
      tester.testTextInput.log.where(
        (call) => call.method == 'TextInput.finishAutofillContext',
      ),
      isNotEmpty,
    );
  });

  testWidgets('the keyboard done key submits the same way as the button', (
    tester,
  ) async {
    final h = (await tester.runAsync(createCloudHarness))!;
    addTearDown(h.dispose);
    h.api.onLogin = (_, _) async => authResult();

    await tester.pumpWidget(
      wrap(SignInPage(gateway: h.services.auth, settings: h.settings)),
    );
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'ahmed@example.com');
    await tester.enterText(fields.at(1), 'password1');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(h.api.calls, contains('login:ahmed@example.com'));
  });
}
