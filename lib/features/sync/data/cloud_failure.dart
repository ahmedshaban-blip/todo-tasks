import 'package:todo_tasks/core/errors/failures.dart';
import 'package:todo_tasks/features/sync/domain/entities/cloud_error.dart';

/// Turns a cloud error into the app's failure vocabulary.
///
/// This is the seam the brief asks for: infrastructure speaks in its own
/// exceptions, and everything above the data layer speaks in [Failure]s.
Failure cloudFailure(CloudException error) => switch (error.kind) {
      CloudErrorKind.offline => NetworkFailure(error.message),
      CloudErrorKind.unauthorized => AuthenticationFailure(error.message),
      CloudErrorKind.conflict => ValidationFailure(error.message),
      CloudErrorKind.badRequest => ValidationFailure(error.message),
      CloudErrorKind.notFound => ServerFailure(404, error.message),
      CloudErrorKind.server => ServerFailure(500, error.message),
      CloudErrorKind.misconfigured => UnexpectedFailure(error.message),
      CloudErrorKind.unknown => UnexpectedFailure(error.message),
    };
