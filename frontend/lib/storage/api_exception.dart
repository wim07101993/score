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
  factory fromProblemDetails({
    required ProblemDetails problem,
  }) {
    return ApiException(
      message: '${problem.status}: ${problem.detail}',
      statusCode: problem.status,
      problem: problem,
    );
  }

  factory fromUnexpectedProblemDetails({
    required ProblemDetails problem,
  }) {
    return ApiException(
      message:
          '${problem.status}: unexpected response from api: ${problem.detail}',
      statusCode: problem.status,
      problem: problem,
    );
  }

  factory fromUnexpectedResponse({
    required http.Response response,
  }) {
    return ApiException(
      message:
          '${response.statusCode}: unexpected response from api: ${response.body}',
      statusCode: response.statusCode,
      problem: null,
    );
  }

  factory fromSendError({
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

/// The server refusing to delete a score because a set or a collection still
/// plays it. Nothing is taken out of a set or a collection behind its owner's
/// back, so the message says where the score is, for whoever wants it gone to
/// take it out of those first.
///
/// The sets and collections are named only when the caller can read them; the
/// ones of other people are counted, because the server does not say what
/// those are called.
class ScoreInUseException({
  required final List<String> sets,
  required final List<String> collections,
  required final int otherSets,
  required final int otherCollections,
  required super.problem,
}) extends ApiException {
  this
    : super(
        message: _messageSayingWhereItIs(
          sets: sets,
          collections: collections,
          otherSets: otherSets,
          otherCollections: otherCollections,
          fallback: problem?.detail,
        ),
        statusCode: problem?.status ?? 409,
      );

  static String _messageSayingWhereItIs({
    required List<String> sets,
    required List<String> collections,
    required int otherSets,
    required int otherCollections,
    required String? fallback,
  }) {
    final places = [
      for (final title in sets)
        if (title.trim().isEmpty) 'an untitled set' else 'the set "$title"',
      for (final title in collections)
        if (title.trim().isEmpty)
          'an untitled collection'
        else
          'the collection "$title"',
      if (otherSets == 1) 'a set of somebody else',
      if (otherSets > 1) '$otherSets sets of other people',
      if (otherCollections == 1) 'a collection of somebody else',
      if (otherCollections > 1) '$otherCollections collections of other people',
    ];
    if (places.isEmpty) {
      return fallback ?? 'The score is in a set or a collection.';
    }
    final where = places.length == 1
        ? places.single
        : '${places.sublist(0, places.length - 1).join(', ')}'
              ' and ${places.last}';
    return 'This score is in $where. Take it out of '
        '${places.length == 1 ? 'there' : 'those'} before deleting it.';
  }
}
