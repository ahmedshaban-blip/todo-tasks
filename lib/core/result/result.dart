import 'package:todo_tasks/core/errors/failures.dart';

/// A call that either produced a value or a [Failure], and never threw.
///
/// Used at the boundaries where a caller has to make a decision about what went
/// wrong (a repository read, a sync attempt, a token restore). Code that cannot
/// fail usefully keeps returning its value directly.
sealed class Result<T> {
  const Result();

  /// The value, or null when this is a failure.
  T? get valueOrNull => switch (this) {
        Ok<T>(:final value) => value,
        Err<T>() => null,
      };

  /// The failure, or null when this succeeded.
  Failure? get failureOrNull => switch (this) {
        Ok<T>() => null,
        Err<T>(:final failure) => failure,
      };

  bool get isOk => this is Ok<T>;

  /// Runs [next] on the value, keeps the failure as it is.
  Result<R> map<R>(R Function(T value) next) => switch (this) {
        Ok<T>(:final value) => Ok<R>(next(value)),
        Err<T>(:final failure) => Err<R>(failure),
      };

  /// Collapses both sides into one value.
  R fold<R>({
    required R Function(T value) ok,
    required R Function(Failure failure) err,
  }) =>
      switch (this) {
        Ok<T>(:final value) => ok(value),
        Err<T>(:final failure) => err(failure),
      };
}

final class Ok<T> extends Result<T> {
  const Ok(this.value);

  final T value;
}

final class Err<T> extends Result<T> {
  const Err(this.failure);

  final Failure failure;
}
