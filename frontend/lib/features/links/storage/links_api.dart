import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart';
import 'package:score/features/links/models.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/scores/storage/scores_api.dart';
import 'package:score/storage/api_exception.dart';
import 'package:score/storage/clients.dart';
import 'package:score/storage/error_extensions.dart';
import 'package:score_api/score_api.dart' as api;
import 'package:tonik_util/tonik_util.dart';

class const LinksApi({
  required final ApiClientFactory clientFactory,
}) {
  api.ScoresApi get _api => clientFactory.build(api.ScoresApi.new);

  /// The API as somebody who has not said who they are reaches it. A link is
  /// opened without a token, and has to be: whoever it was handed to has none,
  /// and asking for one would turn them away before the request was sent.
  api.ScoresApi get _apiWithoutToken => api.ScoresApi(
    api.CustomServer(
      baseUrl: clientFactory.config.baseUrl.toString(),
      serverConfig: ServerConfig.client(clientFactory.inner),
    ),
  );

  /// Makes a link to the score that works for the given number of days. Every
  /// call makes another one; the ones the score already has are left alone.
  Future<Link> createLink(String scoreId, {required int days}) async {
    final result = await _api.createScoreLink(
      scoreId: scoreId,
      body: api.WriteLink(expiresInDays: days),
    );
    return switch (result) {
      TonikSuccess(:final value) => switch (value) {
        api.CreateScoreLinkResponse201(:final body) => body.toLink(),
        api.CreateScoreLinkResponse400(:final body) =>
          throw body.toApiException(),
        api.CreateScoreLinkResponse401(:final body) =>
          throw body.toApiException(),
        api.CreateScoreLinkResponse403(:final body) =>
          throw body.toApiException(),
        api.CreateScoreLinkResponse404(:final body) =>
          throw body.toApiException(),
        api.CreateScoreLinkResponse413(:final body) =>
          throw body.toApiException(),
        api.CreateScoreLinkResponse415(:final body) =>
          throw body.toApiException(),
        api.CreateScoreLinkResponseDefault(:final body) =>
          throw body.toApiException(),
      },
      TonikError() => throw result.toApiException(),
    };
  }

  /// The link and what the score it opens says about itself, or nothing when
  /// the link opens nothing: it has run out, its score is gone, or it never
  /// was a link. The server does not tell those apart, so neither can this.
  Future<({Link link, Score score})?> getLink(String linkId) async {
    final result = await _apiWithoutToken.getLink(linkId: linkId);
    return switch (result) {
      TonikSuccess(:final value) => switch (value) {
        api.GetLinkResponse200(
          body: api.LinksLinkIdGet200ResponseJson(:final body),
        ) =>
          (link: body.toLink(), score: body.score.toScore()),
        api.GetLinkResponse200() => throw ApiException.fromUnexpectedResponse(
          response: result.response,
        ),
        api.GetLinkResponse404(:final body)
            when body.errorCode == ErrorCode.linkNotFound =>
          null,
        // The one thing the server can find wrong with this request is an id
        // that is not an id: an address that lost a piece on its way here. It
        // opens nothing, the same as one that was never given out.
        api.GetLinkResponse400(:final body)
            when body.errorCode == ErrorCode.invalidRequest =>
          null,
        api.GetLinkResponse400(:final body) => throw body.toApiException(),
        api.GetLinkResponse404(:final body) => throw body.toApiException(),
        api.GetLinkResponseDefault(:final body) => throw body.toApiException(),
      },
      TonikError() => throw result.toApiException(),
    };
  }

  /// The document of the score a link opens, or nothing when the link opens
  /// nothing.
  Future<String?> getLinkMusicXml(String linkId) async {
    final Response response;
    try {
      response = await clientFactory.inner.get(
        clientFactory.config.path('links/$linkId'),
        headers: {HttpHeaders.acceptHeader: Score.mediaType},
      );
    } catch (error) {
      if (!isNetworkFailure(error)) rethrow;
      throw ApiException.fromSendError(error: error);
    }

    if (response.statusCode == HttpStatus.notFound &&
        response.problem?.errorCode == ErrorCode.linkNotFound) {
      return null;
    }

    final contentType = response.headers[HttpHeaders.contentTypeHeader];
    if (response.statusCode == HttpStatus.ok &&
        contentType == Score.mediaType) {
      return utf8.decode(response.bodyBytes);
    }

    throw response.problem?.toApiException() ??
        ApiException.fromUnexpectedResponse(response: response);
  }

  Future<bool> canBeReached() => clientFactory.canBeReached();
}

extension on api.Link {
  Link toLink() => Link(id: id, expiresAt: expiresAt);
}
