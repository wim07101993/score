import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:score/storage/api_exception.dart';
import 'package:score_api/score_api.dart' show ProblemDetails;
import 'package:tonik_util/tonik_util.dart';

extension ApiHttpResponseExtensions on http.Response {
  ProblemDetails? get problem {
    try {
      return ProblemDetails.fromJson(jsonDecode(body));
    } catch (_) {
      return null;
    }
  }
}

extension ProblemDetailsExtensions on ProblemDetails {
  ApiException toApiException() => switch (errorCode) {
    ErrorCode.endpointNotFound || ErrorCode.methodNotAllowed =>
      ApiException.fromUnexpectedProblemDetails(problem: this),
    ErrorCode.scoreAlreadyInCollection => ScoreAlreadyInCollectionException(
      entryId: entryId ?? '',
      problem: this,
    ),
    ErrorCode.scoreInUse => ScoreInUseException(
      sets: [...?usedInSets?.map((set) => set.title)],
      collections: [
        ...?usedInCollections?.map((collection) => collection.title),
      ],
      otherSets: usedInOtherSets ?? 0,
      otherCollections: usedInOtherCollections ?? 0,
      problem: this,
    ),
    _ => ApiException.fromProblemDetails(problem: this),
  };
}

extension TonikErrorExtensions<ApiResponse>
    on TonikError<ApiResponse, http.Response> {
  ApiException toApiException() {
    final response = this.response;
    if (response == null) {
      if (isNetworkFailure(error)) {
        return ApiException.fromSendError(error: error);
      }
      Error.throwWithStackTrace(error, stackTrace);
    }

    if (response.problem case final problem?) {
      return problem.toApiException();
    }

    return ApiException.fromUnexpectedResponse(response: response);
  }
}

bool isNetworkFailure(Object error) =>
    error is http.ClientException ||
    error is TimeoutException ||
    error is IOException;
