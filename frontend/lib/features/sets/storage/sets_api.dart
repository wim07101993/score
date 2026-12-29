import 'dart:typed_data';
import 'dart:ui';

import 'package:score/features/notation/annotations/stroke.dart';
import 'package:score/features/scores/models/score_view_settings.dart';
import 'package:score/features/sets/models.dart';
import 'package:score/features/sync/models/syncable.dart';
import 'package:score/storage/api_exception.dart';
import 'package:score/storage/clients.dart';
import 'package:score/storage/error_extensions.dart';
import 'package:score_api/score_api.dart' as api;
import 'package:songbird_score/songbird_score.dart' show Fraction;
import 'package:tonik_util/tonik_util.dart';

class const SetsApi({
  required final ApiClientFactory clientFactory,
}) implements SyncApi<ScoreSet> {
  api.SetsApi get _api => clientFactory.build(api.SetsApi.new);

  @override
  Future<SyncChanges<ScoreSet>> listChanges({
    required DateTime since,
    DateTime? until,
  }) async {
    final result = await _api.listSets(
      changesSince: since,
      changesUntil: until ?? endOfTime,
    );
    return switch (result) {
      TonikSuccess(:final value) => switch (value) {
        api.ListSetsResponse200(:final body) => (
          changed: body
              .whereType<api.ListedSetSet>()
              .map((el) => el.value.toScoreSet())
              .toList(growable: false),
          deleted: body
              .whereType<api.ListedSetDeletedResource>()
              .map(
                (el) => DeletedEntity(
                  id: el.value.id,
                  deletedAt: el.value.deletedAt,
                ),
              )
              .toList(growable: false),
        ),
        api.ListSetsResponse400(:final body) => throw body.toApiException(),
        api.ListSetsResponse401(:final body) => throw body.toApiException(),
        api.ListSetsResponse403(:final body) => throw body.toApiException(),
        api.ListSetsResponseDefault(:final body) => throw body.toApiException(),
      },
      TonikError() => throw result.toApiException(),
    };
  }

  Future<ScoreSet?> getSet(String setId) async {
    final result = await _api.getSet(setId: setId);
    return switch (result) {
      TonikSuccess(:final value) => switch (value) {
        api.GetSetResponse200(:final body) => body.toScoreSet(),
        api.GetSetResponse404(:final body)
            when body.errorCode == ErrorCode.setNotFound =>
          null,
        api.GetSetResponse400(:final body) => throw body.toApiException(),
        api.GetSetResponse401(:final body) => throw body.toApiException(),
        api.GetSetResponse403(:final body) => throw body.toApiException(),
        api.GetSetResponse404(:final body) => throw body.toApiException(),
        api.GetSetResponseDefault(:final body) => throw body.toApiException(),
      },
      TonikError() => throw result.toApiException(),
    };
  }

  Future<ScoreSet> putSet(
    String setId,
    Map<String, Object?> writeSet,
  ) async {
    final result = await _api.putSet(
      setId: setId,
      body: api.WriteSet.fromJson(writeSet),
    );
    return switch (result) {
      TonikSuccess(:final value) => switch (value) {
        api.PutSetResponse200(:final body) => body.toScoreSet(),
        api.PutSetResponse400(:final body) => throw body.toApiException(),
        api.PutSetResponse401(:final body) => throw body.toApiException(),
        api.PutSetResponse403(:final body) => throw body.toApiException(),
        api.PutSetResponse413(:final body) => throw body.toApiException(),
        api.PutSetResponse415(:final body) => throw body.toApiException(),
        api.PutSetResponseDefault(:final body) => throw body.toApiException(),
      },
      TonikError() => throw result.toApiException(),
    };
  }

  Future<({SetEntry entry, int? position})> putEntry(
    String setId,
    String entryId,
    Map<String, Object?> writeEntry,
  ) async {
    final result = await _api.putSetEntry(
      setId: setId,
      entryId: entryId,
      body: api.WriteSetEntry.fromJson(writeEntry),
    );
    return switch (result) {
      TonikSuccess(:final value) => switch (value) {
        api.PutSetEntryResponse200(:final body) => (
          entry: body.toSetEntry(),
          position: body.position,
        ),
        api.PutSetEntryResponse400(:final body) => throw body.toApiException(),
        api.PutSetEntryResponse401(:final body) => throw body.toApiException(),
        api.PutSetEntryResponse403(:final body) => throw body.toApiException(),
        api.PutSetEntryResponse404(:final body) => throw body.toApiException(),
        api.PutSetEntryResponse413(:final body) => throw body.toApiException(),
        api.PutSetEntryResponse415(:final body) => throw body.toApiException(),
        api.PutSetEntryResponseDefault(:final body) =>
          throw body.toApiException(),
      },
      TonikError() => throw result.toApiException(),
    };
  }

  Future<void> deleteEntry(
    String setId,
    String entryId,
  ) async {
    final result = await _api.deleteSetEntry(
      setId: setId,
      entryId: entryId,
    );
    switch (result) {
      case TonikSuccess(:final value):
        switch (value) {
          case api.DeleteSetEntryResponse204():
            return;
          case api.DeleteSetEntryResponse404(:final body)
              when body.errorCode == ErrorCode.setNotFound ||
                  body.errorCode == ErrorCode.setEntryNotFound:
            return;
          case api.DeleteSetEntryResponse400(:final body):
            throw body.toApiException();
          case api.DeleteSetEntryResponse401(:final body):
            throw body.toApiException();
          case api.DeleteSetEntryResponse403(:final body):
            throw body.toApiException();
          case api.DeleteSetEntryResponse404(:final body):
            throw body.toApiException();
          case api.DeleteSetEntryResponseDefault(:final body):
            throw body.toApiException();
        }
      case TonikError():
        throw result.toApiException();
    }
  }

  Future<ScoreViewSettings> putEntryView(
    String setId,
    String entryId,
    Map<String, Object?> writeView,
  ) async {
    final result = await _api.putSetEntryView(
      setId: setId,
      entryId: entryId,
      body: api.WriteEntryView.fromJson(writeView),
    );
    return switch (result) {
      TonikSuccess(:final value) => switch (value) {
        api.PutSetEntryViewResponse200(:final body) =>
          body.toScoreViewSettings(),
        api.PutSetEntryViewResponse400(:final body) =>
          throw body.toApiException(),
        api.PutSetEntryViewResponse401(:final body) =>
          throw body.toApiException(),
        api.PutSetEntryViewResponse403(:final body) =>
          throw body.toApiException(),
        api.PutSetEntryViewResponse404(:final body) =>
          throw body.toApiException(),
        api.PutSetEntryViewResponse413(:final body) =>
          throw body.toApiException(),
        api.PutSetEntryViewResponse415(:final body) =>
          throw body.toApiException(),
        api.PutSetEntryViewResponseDefault(:final body) =>
          throw body.toApiException(),
      },
      TonikError() => throw result.toApiException(),
    };
  }

  Future<List<Stroke>> putEntryAnnotations(
    String setId,
    String entryId,
    List<Stroke> strokes,
  ) async {
    final result = await _api.putSetEntryAnnotations(
      setId: setId,
      entryId: entryId,
      body: api.SetEntryAnnotations(
        strokes: strokes
            .map((stroke) => api.Stroke.fromJson(stroke.toJson()))
            .toList(growable: false),
      ),
    );
    return switch (result) {
      TonikSuccess(:final value) => switch (value) {
        api.PutSetEntryAnnotationsResponse200(:final body) => body.toStrokes(),
        api.PutSetEntryAnnotationsResponse400(:final body) =>
          throw body.toApiException(),
        api.PutSetEntryAnnotationsResponse401(:final body) =>
          throw body.toApiException(),
        api.PutSetEntryAnnotationsResponse403(:final body) =>
          throw body.toApiException(),
        api.PutSetEntryAnnotationsResponse404(:final body) =>
          throw body.toApiException(),
        api.PutSetEntryAnnotationsResponse413(:final body) =>
          throw body.toApiException(),
        api.PutSetEntryAnnotationsResponse415(:final body) =>
          throw body.toApiException(),
        api.PutSetEntryAnnotationsResponseDefault(:final body) =>
          throw body.toApiException(),
      },
      TonikError() => throw result.toApiException(),
    };
  }

  /// The music of an entry as the set plays it, and `null` when the entry is not
  /// there or has none.
  Future<String?> getEntryScore(String setId, String entryId) async {
    final result = await _api.getSetEntryScore(setId: setId, entryId: entryId);
    return switch (result) {
      TonikSuccess(:final value) => switch (value) {
        api.GetSetEntryScoreResponse200(:final body) => body,
        api.GetSetEntryScoreResponse404(:final body)
            when body.errorCode == ErrorCode.setEntryNotFound =>
          null,
        api.GetSetEntryScoreResponse400(:final body) =>
          throw body.toApiException(),
        api.GetSetEntryScoreResponse401(:final body) =>
          throw body.toApiException(),
        api.GetSetEntryScoreResponse403(:final body) =>
          throw body.toApiException(),
        api.GetSetEntryScoreResponse404(:final body) =>
          throw body.toApiException(),
        api.GetSetEntryScoreResponseDefault(:final body) =>
          throw body.toApiException(),
      },
      TonikError() => throw result.toApiException(),
    };
  }

  /// Has the entry play the newest version of its score.
  Future<SetEntry> updateEntryScore(String setId, String entryId) async {
    final result = await _api.putSetEntryScore(setId: setId, entryId: entryId);
    return switch (result) {
      TonikSuccess(:final value) => switch (value) {
        api.PutSetEntryScoreResponse200(:final body) => body.toSetEntry(),
        api.PutSetEntryScoreResponse400(:final body) =>
          throw body.toApiException(),
        api.PutSetEntryScoreResponse401(:final body) =>
          throw body.toApiException(),
        api.PutSetEntryScoreResponse403(:final body) =>
          throw body.toApiException(),
        api.PutSetEntryScoreResponse404(:final body) =>
          throw body.toApiException(),
        api.PutSetEntryScoreResponseDefault(:final body) =>
          throw body.toApiException(),
      },
      TonikError() => throw result.toApiException(),
    };
  }

  /// The poster of [setId]: its picture and entity tag, or only the tag
  /// when it is one of those in [ifNoneMatch] — the picture the caller kept is
  /// still the poster. `null` when the set has none, or is not there, or is
  /// not one this user can read, which to a device that is asking after a
  /// poster comes to the same thing.
  Future<FetchedPoster?> getPoster(String setId, {String? ifNoneMatch}) async {
    final result = await _api.getSetPoster(
      setId: setId,
      ifNoneMatch: ifNoneMatch,
    );
    return switch (result) {
      TonikSuccess(:final value) => switch (value) {
        api.GetSetPosterResponse200(:final body) => PosterPicture(
          etag: body.eTag,
          picture: switch (body) {
            api.SetsSetIdPosterGet200ResponseJpeg(:final body) ||
            api.SetsSetIdPosterGet200ResponsePng(:final body) ||
            api.SetsSetIdPosterGet200ResponseWebp(
              :final body,
            ) => Uint8List.fromList(body.toBytes()),
          },
        ),
        api.GetSetPosterResponse304(:final body) => PosterNotModified(
          etag: body.eTag,
        ),
        api.GetSetPosterResponse404(:final body)
            when body.errorCode == ErrorCode.setPosterNotFound ||
                body.errorCode == ErrorCode.setNotFound =>
          null,
        api.GetSetPosterResponse400(:final body) => throw body.toApiException(),
        api.GetSetPosterResponse401(:final body) => throw body.toApiException(),
        api.GetSetPosterResponse403(:final body) => throw body.toApiException(),
        api.GetSetPosterResponse404(:final body) => throw body.toApiException(),
        api.GetSetPosterResponseDefault(:final body) =>
          throw body.toApiException(),
      },
      TonikError() => throw result.toApiException(),
    };
  }

  /// Puts [picture] up as the poster of [setId], sent as [mediaType], which is
  /// one of [posterMediaTypes], and answers the entity tag it is now known by.
  Future<String> putPoster(
    String setId,
    String mediaType,
    Uint8List picture,
  ) async {
    final file = TonikFileBytes(picture);
    final result = await _api.putSetPoster(
      setId: setId,
      body: switch (mediaType) {
        'image/jpeg' => api.SetsSetIdPosterPutBodyRequestBodyJpeg(file),
        'image/png' => api.SetsSetIdPosterPutBodyRequestBodyPng(file),
        'image/webp' => api.SetsSetIdPosterPutBodyRequestBodyWebp(file),
        _ => throw ArgumentError.value(
          mediaType,
          'mediaType',
          'not a kind of picture a poster can be',
        ),
      },
    );
    return switch (result) {
      TonikSuccess(:final value) => switch (value) {
        api.PutSetPosterResponse204(:final body) => body.eTag,
        api.PutSetPosterResponse400(:final body) => throw body.toApiException(),
        api.PutSetPosterResponse401(:final body) => throw body.toApiException(),
        api.PutSetPosterResponse403(:final body) => throw body.toApiException(),
        api.PutSetPosterResponse404(:final body) => throw body.toApiException(),
        api.PutSetPosterResponse413(:final body) => throw body.toApiException(),
        api.PutSetPosterResponse415(:final body) => throw body.toApiException(),
        api.PutSetPosterResponseDefault(:final body) =>
          throw body.toApiException(),
      },
      TonikError() => throw result.toApiException(),
    };
  }

  Future<void> deletePoster(String setId) async {
    final result = await _api.deleteSetPoster(setId: setId);
    switch (result) {
      case TonikSuccess(:final value):
        switch (value) {
          case api.DeleteSetPosterResponse204():
            return;
          case api.DeleteSetPosterResponse400(:final body):
            throw body.toApiException();
          case api.DeleteSetPosterResponse401(:final body):
            throw body.toApiException();
          case api.DeleteSetPosterResponse403(:final body):
            throw body.toApiException();
          case api.DeleteSetPosterResponse404(:final body):
            throw body.toApiException();
          case api.DeleteSetPosterResponseDefault(:final body):
            throw body.toApiException();
        }
      case TonikError():
        throw result.toApiException();
    }
  }

  Future<void> deleteSet(String setId) async {
    final result = await _api.deleteSet(setId: setId);
    switch (result) {
      case TonikSuccess(:final value):
        switch (value) {
          // Only answered when the scores are asked to go too, which they
          // are not here; the set is deleted either way.
          case api.DeleteSetResponse200():
          case api.DeleteSetResponse204():
            return;
          case api.DeleteSetResponse404(:final body)
              when body.errorCode == ErrorCode.setNotFound ||
                  body.errorCode == ErrorCode.setEntryNotFound:
            return;
          case api.DeleteSetResponse400(:final body):
            throw body.toApiException();
          case api.DeleteSetResponse401(:final body):
            throw body.toApiException();
          case api.DeleteSetResponse403(:final body):
            throw body.toApiException();
          case api.DeleteSetResponse404(:final body):
            throw body.toApiException();
          case api.DeleteSetResponseDefault(:final body):
            throw body.toApiException();
        }
      case TonikError():
        throw result.toApiException();
    }
  }

  /// Deletes the set and, in the same request, every score in it that is in
  /// no other set and no collection. Answers which scores were deleted and
  /// which were kept for being somewhere else.
  ///
  /// Unlike [deleteSet], a set that is already gone is not taken as done: the
  /// scores in it were asked to go too, and were not.
  Future<({List<String> deleted, List<String> kept})> deleteSetWithItsScores(
    String setId,
  ) async {
    final result = await _api.deleteSet(setId: setId, withScores: true);
    switch (result) {
      case TonikSuccess(:final value):
        switch (value) {
          case api.DeleteSetResponse200(:final body):
            return (deleted: body.deleted, kept: body.kept);
          case api.DeleteSetResponse204():
            throw ApiException(
              message:
                  'The server deleted the set, but did not say what became '
                  'of its scores.',
              statusCode: 204,
              problem: null,
            );
          case api.DeleteSetResponse400(:final body):
            throw body.toApiException();
          case api.DeleteSetResponse401(:final body):
            throw body.toApiException();
          case api.DeleteSetResponse403(:final body):
            throw body.toApiException();
          case api.DeleteSetResponse404(:final body):
            throw body.toApiException();
          case api.DeleteSetResponseDefault(:final body):
            throw body.toApiException();
        }
      case TonikError():
        throw result.toApiException();
    }
  }

  Future<void> putFavourite(String setId) async {
    final result = await _api.putSetFavourite(setId: setId);
    switch (result) {
      case TonikSuccess(:final value):
        switch (value) {
          case api.PutSetFavouriteResponse204():
            return;
          case api.PutSetFavouriteResponse400(:final body):
            throw body.toApiException();
          case api.PutSetFavouriteResponse401(:final body):
            throw body.toApiException();
          case api.PutSetFavouriteResponse403(:final body):
            throw body.toApiException();
          case api.PutSetFavouriteResponse404(:final body):
            throw body.toApiException();
          case api.PutSetFavouriteResponseDefault(:final body):
            throw body.toApiException();
        }
      case TonikError():
        throw result.toApiException();
    }
  }

  Future<void> deleteFavourite(String setId) async {
    final result = await _api.deleteSetFavourite(setId: setId);
    switch (result) {
      case TonikSuccess(:final value):
        switch (value) {
          case api.DeleteSetFavouriteResponse204():
            return;
          case api.DeleteSetFavouriteResponse400(:final body):
            throw body.toApiException();
          case api.DeleteSetFavouriteResponse401(:final body):
            throw body.toApiException();
          case api.DeleteSetFavouriteResponse403(:final body):
            throw body.toApiException();
          case api.DeleteSetFavouriteResponse404(:final body):
            throw body.toApiException();
          case api.DeleteSetFavouriteResponseDefault(:final body):
            throw body.toApiException();
        }
      case TonikError():
        throw result.toApiException();
    }
  }

  @override
  Future<bool> canBeReached() => clientFactory.canBeReached();
}

extension on api.Set {
  ScoreSet toScoreSet() => ScoreSet(
    id: id,
    title: title,
    description: description,
    entries: entries.map((el) => el.toSetEntry()).toList(growable: false),
    sharedWith: sharedWith,
    isOwner: isOwner,
    hasPoster: hasPoster,
    isFavourite: isFavourite,
    lastChangedAt: lastChangedAt,
  );
}

extension on api.SetEntry {
  SetEntry toSetEntry() => SetEntry(
    id: id,
    scoreId: scoreIdOf(scoreId),
    scoreDigest: scoreDigest,
    hasNewerScore: hasNewerScore,
    description: description,
    transposition: transposition,
    view: view.toScoreViewSettings(),
    strokes: annotations.toStrokes(),
  );
}

extension on api.SetEntryAnnotations {
  List<Stroke> toStrokes() => strokes
      .map(
        (stroke) => Stroke(
          partId: stroke.partId,
          staff: stroke.staff,
          measure: stroke.measure,
          position: Fraction.parse(stroke.position),
          color: colorFromHex(stroke.color ?? ''),
          points: [
            for (final point in stroke.points) Offset(point[0], point[1]),
          ],
        ),
      )
      .toList(growable: false);
}

extension on api.EntryView {
  ScoreViewSettings toScoreViewSettings() => ScoreViewSettings(
    transposition: transposition,
    hiddenParts: hiddenParts,
    zoom: zoom,
  );
}

/// What the server answers when asked for the poster of a set, with the
/// entity tag of the poster that is up.
sealed class const FetchedPoster({required final String etag});

/// The poster, picture and all: the caller had none, or not this one.
final class const PosterPicture({
  required super.etag,
  required final Uint8List picture,
}) extends FetchedPoster;

/// The picture the caller kept is still the poster, and is not sent again.
final class const PosterNotModified({required super.etag})
    extends FetchedPoster;
