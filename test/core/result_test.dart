import 'package:flutter_test/flutter_test.dart';

import 'package:todo_tasks/core/errors/exceptions.dart';
import 'package:todo_tasks/core/errors/failures.dart';
import 'package:todo_tasks/core/result/result.dart';

void main() {
  group('Result', () {
    test('carries a value and reports success', () {
      const Result<int> result = Ok<int>(7);

      expect(result.isOk, isTrue);
      expect(result.valueOrNull, 7);
      expect(result.failureOrNull, isNull);
    });

    test('carries a failure and reports it', () {
      const Result<int> result = Err<int>(NetworkFailure());

      expect(result.isOk, isFalse);
      expect(result.valueOrNull, isNull);
      expect(result.failureOrNull, isA<NetworkFailure>());
    });

    test('map runs on a value and passes a failure through', () {
      expect(const Ok<int>(2).map((value) => value * 3).valueOrNull, 6);
      final Err<int> failed = const Err<int>(TimeoutFailure());
      final Result<String> mapped = failed.map((value) => '$value');
      expect(mapped.failureOrNull, isA<TimeoutFailure>());
    });

    test('fold reads both sides', () {
      expect(
        const Ok<int>(2).fold(ok: (value) => 'ok $value', err: (f) => 'no'),
        'ok 2',
      );
      expect(
        const Err<int>(CacheFailure())
            .fold(ok: (value) => 'ok', err: (failure) => failure.message),
        'The local copy could not be read.',
      );
    });
  });

  group('failureFrom', () {
    test('translates every infrastructure exception', () {
      expect(failureFrom(const NetworkException()), isA<NetworkFailure>());
      expect(
        failureFrom(const RequestTimeoutException()),
        isA<TimeoutFailure>(),
      );
      expect(failureFrom(const CacheException()), isA<CacheFailure>());
      expect(
        failureFrom(const AuthenticationException()),
        isA<AuthenticationFailure>(),
      );
      expect(
        failureFrom(const AuthorizationException()),
        isA<AuthorizationFailure>(),
      );
      expect(
        failureFrom(const ValidationException()),
        isA<ValidationFailure>(),
      );
      expect(
        failureFrom(const UnexpectedException()),
        isA<UnexpectedFailure>(),
      );
    });

    test('keeps the status code of a server failure', () {
      final failure = failureFrom(const ServerException(503));
      expect(failure, isA<ServerFailure>());
      expect((failure as ServerFailure).status, 503);
    });

    test('passes a failure straight through', () {
      const failure = NetworkFailure('offline');
      expect(failureFrom(failure), same(failure));
    });

    test('turns an unknown object into the generic failure', () {
      final failure = failureFrom(StateError('boom'));
      expect(failure, isA<UnexpectedFailure>());
      expect(failure.message, 'Something went wrong.');
    });
  });
}
