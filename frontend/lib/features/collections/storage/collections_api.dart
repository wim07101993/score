import 'dart:typed_data';

import 'package:score/features/collections/models/collection.dart';
import 'package:score/features/collections/models/collection_cover.dart';
import 'package:score/features/collections/models/collection_entry.dart';
import 'package:score/features/scores/models/score_view_settings.dart';
import 'package:score/features/sync/models/syncable.dart';
import 'package:score/storage/api_exception.dart';
import 'package:score/storage/clients.dart';
import 'package:score/storage/error_extensions.dart';
import 'package:score_api/score_api.dart' as api;
import 'package:tonik_util/tonik_util.dart';

class const CollectionsApi({
  required final ApiClientFactory clientFactory,
}) implements SyncApi<Collection> {
  api.CollectionsApi get _api => clientFactory.build(api.CollectionsApi.new);

  @override
  Future<SyncChanges<Collection>> listChanges({
    required DateTime since,
    DateTime? until,
  }) async {
    final result = await _api.listCollections(
      changesSince: since,
      changesUntil: until ?? endOfTime,
    );
    return switch (result) {
      TonikSuccess(:final value) => switch (value) {
        api.ListCollectionsResponse200(:final body) => (
          changed: body
              .whereType<api.ListedCollectionCollection>()
              .map((el) => el.value.toCollection())
              .toList(growable: false),
          deleted: body
              .whereType<api.ListedCollectionDeletedResource>()
              .map(
                (el) => DeletedEntity(
                  id: el.value.id,
                  deletedAt: el.value.deletedAt,
                ),
              )
              .toList(growable: false),
        ),
        api.ListCollectionsResponse400(:final body) =>
          throw body.toApiException(),
        api.ListCollectionsResponse401(:final body) =>
          throw body.toApiException(),
        api.ListCollectionsResponse403(:final body) =>
          throw body.toApiException(),
        api.ListCollectionsResponseDefault(:final body) =>
          throw body.toApiException(),
      },
      TonikError() => throw result.toApiException(),
    };
  }

  Future<Collection?> getCollection(String collectionId) async {
    final result = await _api.getCollection(collectionId: collectionId);
    return switch (result) {
      TonikSuccess(:final value) => switch (value) {
        api.GetCollectionResponse200(:final body) => body.toCollection(),
        api.GetCollectionResponse404(:final body)
            when body.errorCode == ErrorCode.collectionNotFound =>
          null,
        api.GetCollectionResponse400(:final body) =>
          throw body.toApiException(),
        api.GetCollectionResponse401(:final body) =>
          throw body.toApiException(),
        api.GetCollectionResponse403(:final body) =>
          throw body.toApiException(),
        api.GetCollectionResponse404(:final body) =>
          throw body.toApiException(),
        api.GetCollectionResponseDefault(:final body) =>
          throw body.toApiException(),
      },
      TonikError() => throw result.toApiException(),
    };
  }

  Future<Collection> putCollection(
    String collectionId,
    Map<String, Object?> writeCollection,
  ) async {
    final result = await _api.putCollection(
      collectionId: collectionId,
      body: api.WriteCollection.fromJson(writeCollection),
    );
    return switch (result) {
      TonikSuccess(:final value) => switch (value) {
        api.PutCollectionResponse200(:final body) => body.toCollection(),
        api.PutCollectionResponse400(:final body) =>
          throw body.toApiException(),
        api.PutCollectionResponse401(:final body) =>
          throw body.toApiException(),
        api.PutCollectionResponse403(:final body) =>
          throw body.toApiException(),
        api.PutCollectionResponse413(:final body) =>
          throw body.toApiException(),
        api.PutCollectionResponse415(:final body) =>
          throw body.toApiException(),
        api.PutCollectionResponseDefault(:final body) =>
          throw body.toApiException(),
      },
      TonikError() => throw result.toApiException(),
    };
  }

  Future<CollectionEntry> putEntry(
    String collectionId,
    String entryId,
    Map<String, Object?> writeEntry,
  ) async {
    final result = await _api.putCollectionEntry(
      collectionId: collectionId,
      entryId: entryId,
      body: api.WriteCollectionEntry.fromJson(writeEntry),
    );
    return switch (result) {
      TonikSuccess(:final value) => switch (value) {
        api.PutCollectionEntryResponse200(:final body) =>
          body.toCollectionEntry(),
        api.PutCollectionEntryResponse400(:final body) =>
          throw body.toApiException(),
        api.PutCollectionEntryResponse401(:final body) =>
          throw body.toApiException(),
        api.PutCollectionEntryResponse403(:final body) =>
          throw body.toApiException(),
        api.PutCollectionEntryResponse404(:final body) =>
          throw body.toApiException(),
        api.PutCollectionEntryResponse409(:final body) =>
          throw body.toApiException(),
        api.PutCollectionEntryResponse413(:final body) =>
          throw body.toApiException(),
        api.PutCollectionEntryResponse415(:final body) =>
          throw body.toApiException(),
        api.PutCollectionEntryResponseDefault(:final body) =>
          throw body.toApiException(),
      },
      TonikError() => throw result.toApiException(),
    };
  }

  Future<void> deleteEntry(
    String collectionId,
    String entryId,
  ) async {
    final result = await _api.deleteCollectionEntry(
      collectionId: collectionId,
      entryId: entryId,
    );
    switch (result) {
      case TonikSuccess(:final value):
        switch (value) {
          case api.DeleteCollectionEntryResponse204():
            return;
          case api.DeleteCollectionEntryResponse404(:final body)
              when body.errorCode == ErrorCode.collectionNotFound ||
                  body.errorCode == ErrorCode.collectionEntryNotFound:
            return;
          case api.DeleteCollectionEntryResponse400(:final body):
            throw body.toApiException();
          case api.DeleteCollectionEntryResponse401(:final body):
            throw body.toApiException();
          case api.DeleteCollectionEntryResponse403(:final body):
            throw body.toApiException();
          case api.DeleteCollectionEntryResponse404(:final body):
            throw body.toApiException();
          case api.DeleteCollectionEntryResponseDefault(:final body):
            throw body.toApiException();
        }
      case TonikError():
        throw result.toApiException();
    }
  }

  Future<ScoreViewSettings> putEntryView(
    String collectionId,
    String entryId,
    Map<String, Object?> writeView,
  ) async {
    final result = await _api.putCollectionEntryView(
      collectionId: collectionId,
      entryId: entryId,
      body: api.WriteEntryView.fromJson(writeView),
    );
    return switch (result) {
      TonikSuccess(:final value) => switch (value) {
        api.PutCollectionEntryViewResponse200(:final body) =>
          body.toScoreViewSettings(),
        api.PutCollectionEntryViewResponse400(:final body) =>
          throw body.toApiException(),
        api.PutCollectionEntryViewResponse401(:final body) =>
          throw body.toApiException(),
        api.PutCollectionEntryViewResponse403(:final body) =>
          throw body.toApiException(),
        api.PutCollectionEntryViewResponse404(:final body) =>
          throw body.toApiException(),
        api.PutCollectionEntryViewResponse413(:final body) =>
          throw body.toApiException(),
        api.PutCollectionEntryViewResponse415(:final body) =>
          throw body.toApiException(),
        api.PutCollectionEntryViewResponseDefault(:final body) =>
          throw body.toApiException(),
      },
      TonikError() => throw result.toApiException(),
    };
  }

  /// The cover art of [collection] as it is now, or nothing when it has none
  /// — or when the collection is not one the caller can read any more, which
  /// a sync will say soon enough.
  ///
  /// A copy that is [kept] is asked about rather than fetched again: while its
  /// tag still holds the server says so, and the copy is the answer. Whatever
  /// comes back is marked as fetched for the collection as it stands here.
  Future<CollectionCover?> getCover(
    Collection collection, {
    CollectionCover? kept,
  }) async {
    final result = await _api.getCollectionCover(
      collectionId: collection.id,
      ifNoneMatch: kept?.etag,
    );
    return switch (result) {
      TonikSuccess(:final value) => switch (value) {
        api.GetCollectionCoverResponse200(:final body) => CollectionCover(
          image: switch (body) {
            api.CollectionsCollectionIdCoverGet200ResponsePng(:final body) ||
            api.CollectionsCollectionIdCoverGet200ResponseJpeg(
              :final body,
            ) => Uint8List.fromList(body.toBytes()),
          },
          etag: body.eTag,
          collectionLastChangedAt: collection.lastChangedAt,
        ),
        api.GetCollectionCoverResponse304() when kept != null => kept.copyWith(
          collectionLastChangedAt: collection.lastChangedAt,
        ),
        api.GetCollectionCoverResponse304() =>
          throw ApiException.fromUnexpectedResponse(response: result.response),
        api.GetCollectionCoverResponse404(:final body)
            when body.errorCode == ErrorCode.collectionCoverNotFound ||
                body.errorCode == ErrorCode.collectionNotFound =>
          null,
        api.GetCollectionCoverResponse400(:final body) =>
          throw body.toApiException(),
        api.GetCollectionCoverResponse401(:final body) =>
          throw body.toApiException(),
        api.GetCollectionCoverResponse403(:final body) =>
          throw body.toApiException(),
        api.GetCollectionCoverResponse404(:final body) =>
          throw body.toApiException(),
        api.GetCollectionCoverResponseDefault(:final body) =>
          throw body.toApiException(),
      },
      TonikError() => throw result.toApiException(),
    };
  }

  /// Gives a collection cover art, or replaces it, and answers the tag the
  /// server serves it under from now on.
  Future<String> putCover(
    String collectionId,
    String mediaType,
    List<int> image,
  ) async {
    final file = TonikFileBytes(image);
    final result = await _api.putCollectionCover(
      collectionId: collectionId,
      body: mediaType == CollectionCover.png
          ? api.CollectionsCollectionIdCoverPutBodyRequestBodyPng(file)
          : api.CollectionsCollectionIdCoverPutBodyRequestBodyJpeg(file),
    );
    return switch (result) {
      TonikSuccess(:final value) => switch (value) {
        api.PutCollectionCoverResponse204(:final body) => body.eTag,
        api.PutCollectionCoverResponse400(:final body) =>
          throw body.toApiException(),
        api.PutCollectionCoverResponse401(:final body) =>
          throw body.toApiException(),
        api.PutCollectionCoverResponse403(:final body) =>
          throw body.toApiException(),
        api.PutCollectionCoverResponse404(:final body) =>
          throw body.toApiException(),
        api.PutCollectionCoverResponse413(:final body) =>
          throw body.toApiException(),
        api.PutCollectionCoverResponse415(:final body) =>
          throw body.toApiException(),
        api.PutCollectionCoverResponseDefault(:final body) =>
          throw body.toApiException(),
      },
      TonikError() => throw result.toApiException(),
    };
  }

  Future<void> deleteCover(String collectionId) async {
    final result = await _api.deleteCollectionCover(
      collectionId: collectionId,
    );
    switch (result) {
      case TonikSuccess(:final value):
        switch (value) {
          case api.DeleteCollectionCoverResponse204():
            return;
          case api.DeleteCollectionCoverResponse400(:final body):
            throw body.toApiException();
          case api.DeleteCollectionCoverResponse401(:final body):
            throw body.toApiException();
          case api.DeleteCollectionCoverResponse403(:final body):
            throw body.toApiException();
          case api.DeleteCollectionCoverResponse404(:final body):
            throw body.toApiException();
          case api.DeleteCollectionCoverResponseDefault(:final body):
            throw body.toApiException();
        }
      case TonikError():
        throw result.toApiException();
    }
  }

  Future<void> deleteCollection(String collectionId) async {
    final result = await _api.deleteCollection(
      collectionId: collectionId,
    );
    switch (result) {
      case TonikSuccess(:final value):
        switch (value) {
          // Only answered when the scores are asked to go too, which they
          // are not here; the collection is deleted either way.
          case api.DeleteCollectionResponse200():
          case api.DeleteCollectionResponse204():
            return;
          case api.DeleteCollectionResponse404(:final body)
              when body.errorCode == ErrorCode.collectionNotFound ||
                  body.errorCode == ErrorCode.collectionEntryNotFound:
            return;
          case api.DeleteCollectionResponse400(:final body):
            throw body.toApiException();
          case api.DeleteCollectionResponse401(:final body):
            throw body.toApiException();
          case api.DeleteCollectionResponse403(:final body):
            throw body.toApiException();
          case api.DeleteCollectionResponse404(:final body):
            throw body.toApiException();
          case api.DeleteCollectionResponseDefault(:final body):
            throw body.toApiException();
        }
      case TonikError():
        throw result.toApiException();
    }
  }

  /// Deletes the collection and, in the same request, every score in it that
  /// is in no set and no other collection. Answers which scores were deleted
  /// and which were kept for being somewhere else.
  ///
  /// Unlike [deleteCollection], a collection that is already gone is not taken
  /// as done: the scores in it were asked to go too, and were not.
  Future<({List<String> deleted, List<String> kept})>
  deleteCollectionWithItsScores(String collectionId) async {
    final result = await _api.deleteCollection(
      collectionId: collectionId,
      withScores: true,
    );
    switch (result) {
      case TonikSuccess(:final value):
        switch (value) {
          case api.DeleteCollectionResponse200(:final body):
            return (deleted: body.deleted, kept: body.kept);
          case api.DeleteCollectionResponse204():
            throw ApiException(
              message:
                  'The server deleted the collection, but did not say what '
                  'became of its scores.',
              statusCode: 204,
              problem: null,
            );
          case api.DeleteCollectionResponse400(:final body):
            throw body.toApiException();
          case api.DeleteCollectionResponse401(:final body):
            throw body.toApiException();
          case api.DeleteCollectionResponse403(:final body):
            throw body.toApiException();
          case api.DeleteCollectionResponse404(:final body):
            throw body.toApiException();
          case api.DeleteCollectionResponseDefault(:final body):
            throw body.toApiException();
        }
      case TonikError():
        throw result.toApiException();
    }
  }

  Future<void> putFavourite(String collectionId) async {
    final result = await _api.putCollectionFavourite(
      collectionId: collectionId,
    );
    switch (result) {
      case TonikSuccess(:final value):
        switch (value) {
          case api.PutCollectionFavouriteResponse204():
            return;
          case api.PutCollectionFavouriteResponse400(:final body):
            throw body.toApiException();
          case api.PutCollectionFavouriteResponse401(:final body):
            throw body.toApiException();
          case api.PutCollectionFavouriteResponse403(:final body):
            throw body.toApiException();
          case api.PutCollectionFavouriteResponse404(:final body):
            throw body.toApiException();
          case api.PutCollectionFavouriteResponseDefault(:final body):
            throw body.toApiException();
        }
      case TonikError():
        throw result.toApiException();
    }
  }

  Future<void> deleteFavourite(String collectionId) async {
    final result = await _api.deleteCollectionFavourite(
      collectionId: collectionId,
    );
    switch (result) {
      case TonikSuccess(:final value):
        switch (value) {
          case api.DeleteCollectionFavouriteResponse204():
            return;
          case api.DeleteCollectionFavouriteResponse400(:final body):
            throw body.toApiException();
          case api.DeleteCollectionFavouriteResponse401(:final body):
            throw body.toApiException();
          case api.DeleteCollectionFavouriteResponse403(:final body):
            throw body.toApiException();
          case api.DeleteCollectionFavouriteResponse404(:final body):
            throw body.toApiException();
          case api.DeleteCollectionFavouriteResponseDefault(:final body):
            throw body.toApiException();
        }
      case TonikError():
        throw result.toApiException();
    }
  }

  @override
  Future<bool> canBeReached() => clientFactory.canBeReached();
}

extension on api.Collection {
  Collection toCollection() => Collection(
    id: id,
    title: title,
    description: description,
    entries: entries
        .map((el) => el.toCollectionEntry())
        .toList(growable: false),
    sharedWith: sharedWith,
    isOwner: isOwner,
    canEdit: canEdit,
    lastChangedAt: lastChangedAt,
    hasCover: hasCover,
    isFavourite: isFavourite,
  );
}

extension on api.CollectionEntry {
  CollectionEntry toCollectionEntry() => CollectionEntry(
    id: id,
    scoreId: scoreId,
    title: title ?? '',
    description: description,
    transposition: transposition,
    view: view.toScoreViewSettings(),
  );
}

extension on api.EntryView {
  ScoreViewSettings toScoreViewSettings() => ScoreViewSettings(
    transposition: transposition,
    hiddenParts: hiddenParts,
    zoom: zoom,
  );
}
