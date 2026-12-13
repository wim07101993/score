import 'package:http/http.dart' as http;
import 'package:score/storage/server_unreachable_exception.dart';
import 'package:score_api/score_api.dart'
    show ProblemDetails, ProblemDetailsErrorCodeModel;

typedef ErrorCode = ProblemDetailsErrorCodeModel;

class ApiException({
  required final String message,
  required final int? statusCode,
  required final ProblemDetails? problem,

  /// What went wrong underneath, when it was not the server that said no:
  /// the logs record this rather than the message, which is for a person.
  final Object? cause,
}) implements Exception {
  factory ApiException.fromProblemDetails({
    required ProblemDetails problem,
  }) {
    return ApiException(
      message: '${problem.status}: ${problem.detail}',
      statusCode: problem.status,
      problem: problem,
    );
  }

  factory ApiException.fromUnexpectedProblemDetails({
    required ProblemDetails problem,
  }) {
    return ApiException(
      message:
          '${problem.status}: unexpected response from api: ${problem.detail}',
      statusCode: problem.status,
      problem: problem,
    );
  }

  factory ApiException.fromUnexpectedResponse({
    required http.Response response,
  }) {
    return ApiException(
      message:
          '${response.statusCode}: unexpected response from api: ${response.body}',
      statusCode: response.statusCode,
      problem: null,
    );
  }

  factory ApiException.fromSendError({
    required Object error,
  }) {
    // A request that never reached the server is what every write tried
    // without a network ends in, and the message is what the page shows: said
    // the way the upload says it, rather than as the exception underneath.
    return ApiException(
      message: const ServerUnreachableException().toString(),
      statusCode: null,
      problem: null,
      cause: error,
    );
  }

  ErrorCode? get errorCode => problem?.errorCode;

  String get detail => problem?.detail ?? message;

  @override
  String toString() => message;
}

class ScoreAlreadyInCollectionException({
  required final String entryId,
  required super.problem,
}) extends ApiException {
  this
    : super(
        message:
            "The score is already in this collection, as entry '$entryId'.",
        statusCode: problem?.status ?? 409,
      );
}
