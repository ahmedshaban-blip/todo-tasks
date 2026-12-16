import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/app/boot/boot_failure_app.dart';
import 'package:todo_tasks/app/boot/boot_failure_log.dart';
import 'package:todo_tasks/app/boot/boot_step.dart';

/// Start-up that cannot leave the person on a splash screen, and that says
/// enough to act on when it fails.
void main() {
  test('a step that throws names itself and keeps the error words', () async {
    await expectLater(
      runBootStep<int>(BootStep.tasks, () async => throw StateError('no file')),
      throwsA(
        isA<BootFailure>()
            .having((failure) => failure.step, 'step', BootStep.tasks)
            .having((failure) => failure.kind, 'kind', BootFailureKind.threw)
            .having((failure) => failure.message, 'message', contains('no file'))
            .having((failure) => failure.stack, 'stack', isNotNull),
      ),
    );
  });

  test('a step that never answers says it ran out of time', () async {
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
            .having((failure) => failure.kind, 'kind', BootFailureKind.timedOut)
            .having((failure) => failure.message, 'message', contains('no answer')),
      ),
    );
  });

  test('an inner step keeps its own name through an outer one', () async {
    await expectLater(
      runBootStep<int>(
        BootStep.container,
        () => runBootStep<int>(BootStep.archive, () async => throw 'nope'),
      ),
      throwsA(
        isA<BootFailure>().having((failure) => failure.step, 'step', BootStep.archive),
      ),
    );
  });

  test('a step that answers in time is passed straight through', () async {
    expect(await runBootStep<int>(BootStep.settings, () async => 7), 7);
  });

  test('the report on disk carries the step, the kind and the stack', () async {
    final dir = await Directory.systemTemp.createTemp('todo_boot_log');
    addTearDown(() async {
      if (await dir.exists()) await dir.delete(recursive: true);
    });

    final path = await BootFailureLog.write(
      BootFailure(
        BootStep.container,
        BootFailureKind.threw,
        'Bad state: no element',
        cause: StateError('no element'),
        stack: StackTrace.current,
      ),
      dataDir: dir.path,
    );

    expect(path, isNotNull);
    final report = await File(path!).readAsString();
    expect(report, contains('step: container'));
    expect(report, contains('kind: threw'));
    expect(report, contains('Bad state: no element'));
    expect(report, contains('boot_test.dart'));
  });

  testWidgets('the failure screen names the step, the error and the file', (
    tester,
  ) async {
    var retries = 0;
    await tester.pumpWidget(
      BootFailureApp(
        failure: const BootFailure(
          BootStep.container,
          BootFailureKind.threw,
          'Bad state: no element',
        ),
        detailsPath: '/data/user/0/app/files/boot-failure.txt',
        onRetry: () async => retries++,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining("preparing the app's services"), findsOneWidget);
    expect(find.textContaining('It threw an error'), findsOneWidget);
    expect(find.text('Bad state: no element'), findsOneWidget);
    expect(find.textContaining('boot-failure.txt'), findsOneWidget);

    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(retries, 1);
  });
}
