import 'dart:async';

/// The steps the app has to get through before it can show a task.
///
/// They are named so a failure can say which one stopped it, in words, instead
/// of leaving the person looking at a splash screen with nothing to report.
enum BootStep { folder, settings, signIn, tasks, archive, unknown }

/// A start-up step that failed or ran out of time.
///
/// The app is not thrown away because of it: the first frame is already on
/// screen, so the failure is shown with the step that failed and a way to try
/// again.
class BootFailure implements Exception {
  const BootFailure(this.step, this.cause);

  final BootStep step;
  final Object cause;

  @override
  String toString() => 'BootFailure(${step.name}): $cause';
}

/// How long any one start-up step may take before the app says so on screen.
///
/// Eight seconds is generous for a file read and a plugin call, and short
/// enough that a wedged one does not become a person staring at a splash
/// screen. It is a limit on waiting, not a claim about how long it takes.
const Duration bootStepTimeout = Duration(seconds: 8);

/// Runs one start-up step, and turns a failure or a timeout into a [BootFailure]
/// that names the step, so the screen can say which one stopped the app.
Future<T> runBootStep<T>(
  BootStep step,
  Future<T> Function() run, {
  Duration timeout = bootStepTimeout,
}) async {
  try {
    return await run().timeout(timeout);
  } on TimeoutException {
    throw BootFailure(step, 'no answer within ${timeout.inSeconds} seconds');
  } on BootFailure {
    rethrow;
  } on Object catch (error) {
    throw BootFailure(step, error);
  }
}
