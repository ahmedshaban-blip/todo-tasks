import 'dart:async';

/// The steps the app has to get through before it can show a task.
///
/// They are named so a failure can say which one stopped it, in words, instead
/// of leaving the person looking at a splash screen with nothing to report.
enum BootStep { folder, settings, signIn, tasks, archive, container, unknown }

/// Whether a step threw or simply never answered.
enum BootFailureKind { threw, timedOut }

/// A start-up step that failed or ran out of time, with enough detail to act on.
///
/// The app is not thrown away because of it: the first frame is already on
/// screen, so the failure is shown with the step, the error's own words, and a
/// way to try again.
class BootFailure implements Exception {
  const BootFailure(
    this.step,
    this.kind,
    this.message, {
    this.cause,
    this.stack,
  });

  final BootStep step;
  final BootFailureKind kind;

  /// The error's own first line: what went wrong, in the words of whoever threw.
  final String message;
  final Object? cause;
  final StackTrace? stack;

  @override
  String toString() => 'BootFailure(${step.name}, ${kind.name}): $message';
}

/// How long any one start-up step may take before the app says so on screen.
///
/// Eight seconds is generous for a file read and a plugin call, and short
/// enough that a wedged one does not become a person staring at a splash
/// screen. It is a limit on waiting, not a claim about how long it takes.
const Duration bootStepTimeout = Duration(seconds: 8);

/// Runs one start-up step, and turns a failure or a timeout into a [BootFailure]
/// that names the step, says whether it threw or ran out of time, and keeps the
/// error's own first line and stack.
Future<T> runBootStep<T>(
  BootStep step,
  Future<T> Function() run, {
  Duration timeout = bootStepTimeout,
}) async {
  try {
    return await run().timeout(timeout);
  } on TimeoutException catch (error, stack) {
    throw BootFailure(
      step,
      BootFailureKind.timedOut,
      'no answer within ${timeout.inSeconds} seconds',
      cause: error,
      stack: stack,
    );
  } on BootFailure {
    // An inner step already named itself; do not rename it.
    rethrow;
  } on Object catch (error, stack) {
    throw BootFailure(
      step,
      BootFailureKind.threw,
      firstLineOf(error),
      cause: error,
      stack: stack,
    );
  }
}

/// The first line of an error's description, which is the part that says what
/// happened; the rest is usually a type name repeated.
String firstLineOf(Object error) {
  final text = error is String ? error : '$error';
  final line = text.split('\n').first.trim();
  return line.isEmpty ? error.runtimeType.toString() : line;
}
