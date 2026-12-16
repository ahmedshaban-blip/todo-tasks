import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/app/boot/boot_failure_app.dart';
import 'package:todo_tasks/app/boot/boot_step.dart';

/// Start-up that cannot leave the person on a splash screen: every step has a
/// limit, a step that fails says which one it was, and the screen that shows it
/// names the step in words and offers to try again.
void main() {
  test('a step that fails names itself', () async {
    await expectLater(
      runBootStep<int>(BootStep.tasks, () async => throw StateError('no file')),
      throwsA(
        isA<BootFailure>()
            .having((failure) => failure.step, 'step', BootStep.tasks)
            .having((failure) => '${failure.cause}', 'cause', contains('no file')),
      ),
    );
  });

  test('a step that never answers runs out of time instead of hanging', () async {
    final never = Completer<int>();
    await expectLater(
      runBootStep<int>(
        BootStep.signIn,
        () => never.future,
        timeout: const Duration(milliseconds: 30),
      ),
      throwsA(
        isA<BootFailure>()
            .having((failure) => failure.step, 'step', BootStep.signIn)
            .having((failure) => '${failure.cause}', 'cause', contains('no answer')),
      ),
    );
  });

  test('a step that answers in time is passed straight through', () async {
    expect(
      await runBootStep<int>(BootStep.settings, () async => 7),
      7,
    );
  });

  testWidgets('the failure screen names the step and offers a retry', (
    tester,
  ) async {
    var retries = 0;
    await tester.pumpWidget(
      BootFailureApp(
        failure: const BootFailure(BootStep.tasks, 'no answer'),
        onRetry: () async => retries++,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('reading the tasks'), findsOneWidget);
    expect(find.textContaining('could not finish starting'), findsOneWidget);

    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(retries, 1);
  });
}
