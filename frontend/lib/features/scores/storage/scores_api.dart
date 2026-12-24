import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart';
import 'package:score/features/scores/models/creators.dart';
import 'package:score/features/scores/models/movement.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:score/features/scores/models/score_metadata.dart';
import 'package:score/features/scores/models/work.dart';
import 'package:score/features/sync/models/syncable.dart';
import 'package:score/storage/api_exception.dart';
import 'package:score/storage/clients.dart';
import 'package:score/storage/error_extensions.dart';
import 'package:score_api/score_api.dart' as api;
import 'package:tonik_util/tonik_util.dart';

class const ScoresApi({
  required final ApiClientFactory clientFactory,
}) implements SyncApi<Score> {
  api.ScoresApi get _api => clientFactory.build(api.ScoresApi.new);

  @override
  Future<SyncChanges<Score>> listChanges({
    required DateTime since,
    DateTime? until,
  }) async {
    // Asked for, unlike the deleted sets and collections, which are always
    // listed: scores could not be deleted at first, and the server leaves the
    // deleted ones out for the builds from then, which would fail to read them.
    final result = await _api.listScores(
      changesSince: since,
      changesUntil: until ?? endOfTime,
      includeDeleted: true,
    );
    return switch (result) {
      TonikSuccess(:final value) => switch (value) {
        api.ListScoresResponse200(:final body) => (
          changed: body
              .whereType<api.ListedScoreScore>()
              .map((el) => el.value.toScore())
              .toList(growable: false),
          deleted: body
              .whereType<api.ListedScoreDeletedResource>()
              .map(
                (el) => DeletedEntity(
                  id: el.value.id,
                  deletedAt: el.value.deletedAt,
                ),
              )
              .toList(growable: false),
        ),
        api.ListScoresResponse400(:final body) => throw body.toApiException(),
        api.ListScoresResponse401(:final body) => throw body.toApiException(),
        api.ListScoresResponse403(:final body) => throw body.toApiException(),
        api.ListScoresResponseDefault(:final body) =>
          throw body.toApiException(),
      },
      TonikError() => throw result.toApiException(),
    };
  }

  Future<Score?> getScore(
    String scoreId,
  ) async {
    final result = await _api.getScore(scoreId: scoreId);
    return switch (result) {
      TonikSuccess(:final value) => switch (value) {
        api.GetScoreResponse200(
          body: api.ScoresScoreIdGet200ResponseJson(:final body),
        ) =>
          body.toScore(),
        api.GetScoreResponse200() => throw ApiException.fromUnexpectedResponse(
          response: result.response,
        ),
        api.GetScoreResponse404(:final body)
            when body.errorCode == ErrorCode.scoreNotFound =>
          null,
        api.GetScoreResponse400(:final body) => throw body.toApiException(),
        api.GetScoreResponse401(:final body) => throw body.toApiException(),
        api.GetScoreResponse403(:final body) => throw body.toApiException(),
        api.GetScoreResponse404(:final body) => throw body.toApiException(),
        api.GetScoreResponseDefault(:final body) => throw body.toApiException(),
      },
      TonikError() => throw result.toApiException(),
    };
  }

  Future<String?> getScoreMusicXml(String scoreId) async {
    const musicxmlContentType = 'application/vnd.recordare.musicxml';
    final Response response;
    try {
      response = await clientFactory.get(
        clientFactory.config.path('scores/$scoreId'),
        headers: {HttpHeaders.acceptHeader: musicxmlContentType},
      );
    } catch (error) {
      if (!isNetworkFailure(error)) rethrow;
      throw ApiException.fromSendError(error: error);
    }

    if (response.statusCode == HttpStatus.notFound &&
        response.problem?.errorCode == ErrorCode.scoreNotFound) {
      return null;
    }

    final contentType = response.headers[HttpHeaders.contentTypeHeader];
    if (response.statusCode == HttpStatus.ok &&
        contentType == musicxmlContentType) {
      return utf8.decode(response.bodyBytes);
    }

    throw response.problem?.toApiException() ??
        ApiException.fromUnexpectedResponse(response: response);
  }

  Future<void> putScore(
    String scoreId,
    String musicXml,
  ) async {
    final result = await _api.putScore(
      scoreId: scoreId,
      body: api.ScoresScoreIdPutBodyRequestBodyVndRecordareMusicxml(musicXml),
    );
    switch (result) {
      case TonikSuccess(:final value):
        switch (value) {
          case api.PutScoreResponse200():
            return;
          case api.PutScoreResponse400(:final body):
            throw body.toApiException();
          case api.PutScoreResponse401(:final body):
            throw body.toApiException();
          case api.PutScoreResponse403(:final body):
            throw body.toApiException();
          case api.PutScoreResponse413(:final body):
            throw body.toApiException();
          case api.PutScoreResponse415(:final body):
            throw body.toApiException();
          case api.PutScoreResponseDefault(:final body):
            throw body.toApiException();
        }
      case TonikError():
        throw result.toApiException();
    }
  }

  /// Deletes the score for everybody. A score that is already gone is what was
  /// asked for, so that is not a failure. One that is still in a set or a
  /// collection is refused with a [ScoreInUseException] saying where.
  Future<void> deleteScore(String scoreId) async {
    final result = await _api.deleteScore(scoreId: scoreId);
    switch (result) {
      case TonikSuccess(:final value):
        switch (value) {
          case api.DeleteScoreResponse204():
            return;
          case api.DeleteScoreResponse404(:final body)
              when body.errorCode == ErrorCode.scoreNotFound:
            return;
          case api.DeleteScoreResponse400(:final body):
            throw body.toApiException();
          case api.DeleteScoreResponse401(:final body):
            throw body.toApiException();
          case api.DeleteScoreResponse403(:final body):
            throw body.toApiException();
          case api.DeleteScoreResponse404(:final body):
            throw body.toApiException();
          case api.DeleteScoreResponse409(:final body):
            throw body.toApiException();
          case api.DeleteScoreResponseDefault(:final body):
            throw body.toApiException();
        }
      case TonikError():
        throw result.toApiException();
    }
  }

  /// Corrects what the score says about itself, and answers the score as the
  /// server now has it. The server writes it into the document as well, so the
  /// document this device holds is not the stored one any more.
  ///
  /// [before] is what the correction started from: the server only writes
  /// what differs between the two, so a field this device left alone is left
  /// alone in the document too, whatever it says there now.
  Future<Score> putScoreMetadata(
    String scoreId,
    ScoreMetadata metadata, {
    required ScoreMetadata before,
  }) async {
    final result = await _api.putScoreMetadata(
      scoreId: scoreId,
      body: api.WriteScoreMetadata(
        work: api.WriteScoreMetadataWorkModel(
          title: metadata.workTitle,
          number: metadata.workNumber,
        ),
        movement: api.WriteScoreMetadataMovementModel(
          title: metadata.movementTitle,
          number: metadata.movementNumber,
        ),
        creators: api.WriteScoreMetadataCreatorsModel(
          composers: metadata.composers,
          lyricists: metadata.lyricists,
        ),
        languages: metadata.languages,
        tags: metadata.tags,
        copyright: metadata.copyright,
        genres: metadata.genres,
        before: api.WriteScoreMetadataBeforeModel(
          work: api.WriteScoreMetadataBeforeWorkModel(
            title: before.workTitle,
            number: before.workNumber,
          ),
          movement: api.WriteScoreMetadataBeforeMovementModel(
            title: before.movementTitle,
            number: before.movementNumber,
          ),
          creators: api.WriteScoreMetadataBeforeCreatorsModel(
            composers: before.composers,
            lyricists: before.lyricists,
          ),
          languages: before.languages,
          copyright: before.copyright,
          genres: before.genres,
        ),
      ),
    );
    return switch (result) {
      TonikSuccess(:final value) => switch (value) {
        api.PutScoreMetadataResponse200(:final body) => body.toScore(),
        api.PutScoreMetadataResponse400(:final body) =>
          throw body.toApiException(),
        api.PutScoreMetadataResponse401(:final body) =>
          throw body.toApiException(),
        api.PutScoreMetadataResponse403(:final body) =>
          throw body.toApiException(),
        api.PutScoreMetadataResponse404(:final body) =>
          throw body.toApiException(),
        api.PutScoreMetadataResponse413(:final body) =>
          throw body.toApiException(),
        api.PutScoreMetadataResponse415(:final body) =>
          throw body.toApiException(),
        api.PutScoreMetadataResponseDefault(:final body) =>
          throw body.toApiException(),
      },
      TonikError() => throw result.toApiException(),
    };
  }

  Future<void> putFavourite(String scoreId) async {
    final result = await _api.putScoreFavourite(scoreId: scoreId);
    switch (result) {
      case TonikSuccess(:final value):
        switch (value) {
          case api.PutScoreFavouriteResponse204():
            return;
          case api.PutScoreFavouriteResponse400(:final body):
            throw body.toApiException();
          case api.PutScoreFavouriteResponse401(:final body):
            throw body.toApiException();
          case api.PutScoreFavouriteResponse403(:final body):
            throw body.toApiException();
          case api.PutScoreFavouriteResponse404(:final body):
            throw body.toApiException();
          case api.PutScoreFavouriteResponseDefault(:final body):
            throw body.toApiException();
        }
      case TonikError():
        throw result.toApiException();
    }
  }

  Future<void> deleteFavourite(String scoreId) async {
    final result = await _api.deleteScoreFavourite(scoreId: scoreId);
    switch (result) {
      case TonikSuccess(:final value):
        switch (value) {
          case api.DeleteScoreFavouriteResponse204():
            return;
          case api.DeleteScoreFavouriteResponse400(:final body):
            throw body.toApiException();
          case api.DeleteScoreFavouriteResponse401(:final body):
            throw body.toApiException();
          case api.DeleteScoreFavouriteResponse403(:final body):
            throw body.toApiException();
          case api.DeleteScoreFavouriteResponse404(:final body):
            throw body.toApiException();
          case api.DeleteScoreFavouriteResponseDefault(:final body):
            throw body.toApiException();
        }
      case TonikError():
        throw result.toApiException();
    }
  }

  @override
  Future<bool> canBeReached() => clientFactory.canBeReached();
}

extension on api.Score {
  Score toScore() => Score(
    id: id,
    work: Work(title: work.title, number: work.number),
    movement: Movement(title: movement.title, number: movement.number),
    creators: Creators(
      composers: creators.composers,
      lyricists: creators.lyricists,
    ),
    languages: languages,
    instruments: instruments,
    lastChangedAt: lastChangedAt,
    tags: tags,
    copyright: copyright,
    genres: genres,
    isFavourite: isFavourite,
  );
}
