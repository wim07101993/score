// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i14;

import 'package:http/http.dart' as _i17;
import 'package:score_api/src/model/write_collection.dart' as _i20;
import 'package:score_api/src/model/write_collection_entry.dart' as _i29;
import 'package:score_api/src/model/write_entry_view.dart' as _i32;
import 'package:score_api/src/operation/delete_collection.dart' as _i5;
import 'package:score_api/src/operation/delete_collection_cover.dart' as _i10;
import 'package:score_api/src/operation/delete_collection_entry.dart' as _i12;
import 'package:score_api/src/operation/delete_collection_favourite.dart'
    as _i7;
import 'package:score_api/src/operation/get_collection.dart' as _i3;
import 'package:score_api/src/operation/get_collection_cover.dart' as _i8;
import 'package:score_api/src/operation/list_collections.dart' as _i2;
import 'package:score_api/src/operation/put_collection.dart' as _i4;
import 'package:score_api/src/operation/put_collection_cover.dart' as _i9;
import 'package:score_api/src/operation/put_collection_entry.dart' as _i11;
import 'package:score_api/src/operation/put_collection_entry_view.dart' as _i13;
import 'package:score_api/src/operation/put_collection_favourite.dart' as _i6;
import 'package:score_api/src/request_body/collections_collection_id_cover_put_body_request_body.dart'
    as _i26;
import 'package:score_api/src/response_wrapper/delete_collection_cover_response.dart'
    as _i27;
import 'package:score_api/src/response_wrapper/delete_collection_entry_response.dart'
    as _i30;
import 'package:score_api/src/response_wrapper/delete_collection_favourite_response.dart'
    as _i23;
import 'package:score_api/src/response_wrapper/delete_collection_response.dart'
    as _i21;
import 'package:score_api/src/response_wrapper/get_collection_cover_response.dart'
    as _i24;
import 'package:score_api/src/response_wrapper/get_collection_response.dart'
    as _i18;
import 'package:score_api/src/response_wrapper/list_collections_response.dart'
    as _i16;
import 'package:score_api/src/response_wrapper/put_collection_cover_response.dart'
    as _i25;
import 'package:score_api/src/response_wrapper/put_collection_entry_response.dart'
    as _i28;
import 'package:score_api/src/response_wrapper/put_collection_entry_view_response.dart'
    as _i31;
import 'package:score_api/src/response_wrapper/put_collection_favourite_response.dart'
    as _i22;
import 'package:score_api/src/response_wrapper/put_collection_response.dart'
    as _i19;
import 'package:score_api/src/server/server.dart' as _i1;
import 'package:tonik_util/tonik_util.dart' as _i15;

/// The unordered groups of scores that belong together: a book, a band's
/// repertoire.
///
class CollectionsApi {
  CollectionsApi(_i1.Server server)
    : _listCollections = _i2.ListCollections(
        server.baseUrl,
        () => server.client,
      ),
      _getCollection = _i3.GetCollection(server.baseUrl, () => server.client),
      _putCollection = _i4.PutCollection(server.baseUrl, () => server.client),
      _deleteCollection = _i5.DeleteCollection(
        server.baseUrl,
        () => server.client,
      ),
      _putCollectionFavourite = _i6.PutCollectionFavourite(
        server.baseUrl,
        () => server.client,
      ),
      _deleteCollectionFavourite = _i7.DeleteCollectionFavourite(
        server.baseUrl,
        () => server.client,
      ),
      _getCollectionCover = _i8.GetCollectionCover(
        server.baseUrl,
        () => server.client,
      ),
      _putCollectionCover = _i9.PutCollectionCover(
        server.baseUrl,
        () => server.client,
      ),
      _deleteCollectionCover = _i10.DeleteCollectionCover(
        server.baseUrl,
        () => server.client,
      ),
      _putCollectionEntry = _i11.PutCollectionEntry(
        server.baseUrl,
        () => server.client,
      ),
      _deleteCollectionEntry = _i12.DeleteCollectionEntry(
        server.baseUrl,
        () => server.client,
      ),
      _putCollectionEntryView = _i13.PutCollectionEntryView(
        server.baseUrl,
        () => server.client,
      );

  final _i2.ListCollections _listCollections;

  final _i3.GetCollection _getCollection;

  final _i4.PutCollection _putCollection;

  final _i5.DeleteCollection _deleteCollection;

  final _i6.PutCollectionFavourite _putCollectionFavourite;

  final _i7.DeleteCollectionFavourite _deleteCollectionFavourite;

  final _i8.GetCollectionCover _getCollectionCover;

  final _i9.PutCollectionCover _putCollectionCover;

  final _i10.DeleteCollectionCover _deleteCollectionCover;

  final _i11.PutCollectionEntry _putCollectionEntry;

  final _i12.DeleteCollectionEntry _deleteCollectionEntry;

  final _i13.PutCollectionEntryView _putCollectionEntryView;

  /// List the collections that changed within a window.
  /// Returns every collection, whoever's it is, whose last change falls within
  /// the given window, most recently changed first. Both ends of the window are
  /// inclusive and both are required: a client synchronises by asking for
  /// everything since the moment it last asked.
  ///
  /// Collections that were deleted within the window are returned too, as
  /// nothing but their id and `deleted_at`, so that a client holding a copy
  /// learns that it is gone rather than syncing it back.
  ///
  /// Requires the `score_viewer` role. A collection names scores but changes
  /// nothing about them, so keeping one asks no more of a user than reading the
  /// scores in it.
  ///
  ///
  /// Security:
  /// - OAuth2: An access token of the OIDC provider the server is configured against, sent as
  /// `Authorization: Bearer {token}`.
  ///
  ///   Required scopes: score_viewer, score_editor
  /// [changesSince] The start of the change window, inclusive.
  /// [changesUntil] The end of the change window, inclusive.
  /// [correlationId] An id a caller ties its own requests together with. The server logs the
  /// request under it and answers a failure with it as the `instance` of the
  /// problem, so that reporting a failure is enough to find it. A caller that
  /// sends nothing, or sends something that is not a uuid, is given one.
  ///
  ///
  /// Parameter examples:
  /// [changesSince]:
  /// **Example**:
  /// ```
  /// 2024-01-01T00:00:00Z
  /// ```
  ///
  /// [changesUntil]:
  /// **Example**:
  /// ```
  /// 2024-01-01T00:00:00Z
  /// ```
  _i14.Future<_i15.TonikResult<_i16.ListCollectionsResponse, _i17.Response>>
  listCollections({
    required _i14.DateTime changesSince,
    required _i14.DateTime changesUntil,
    _i14.String? correlationId,
    _i15.TonikCancellation? cancellation,
  }) async => this._listCollections(
    changesSince: changesSince,
    changesUntil: changesUntil,
    correlationId: correlationId,
    cancellation: cancellation,
  );

  /// Fetch a single collection.
  /// Returns the collection, whoever's it is: every score viewer can read it.
  /// `can_edit` says whether the caller may change it, and `shared_with`, who
  /// else may, is only filled in for the owner.
  ///
  /// The pieces come back by title. A collection has no order of its own, so that
  /// is not one: it is the order a list somebody is looking through should be in.
  ///
  /// Requires the `score_viewer` role.
  ///
  ///
  /// Security:
  /// - OAuth2: An access token of the OIDC provider the server is configured against, sent as
  /// `Authorization: Bearer {token}`.
  ///
  ///   Required scopes: score_viewer, score_editor
  /// [collectionId] The id the collection is stored under.
  /// [correlationId] An id a caller ties its own requests together with. The server logs the
  /// request under it and answers a failure with it as the `instance` of the
  /// problem, so that reporting a failure is enough to find it. A caller that
  /// sends nothing, or sends something that is not a uuid, is given one.
  ///
  _i14.Future<_i15.TonikResult<_i18.GetCollectionResponse, _i17.Response>>
  getCollection({
    required _i14.String collectionId,
    _i14.String? correlationId,
    _i15.TonikCancellation? cancellation,
  }) async => this._getCollection(
    collectionId: collectionId,
    correlationId: correlationId,
    cancellation: cancellation,
  );

  /// Create or replace a collection.
  /// Stores the collection under the given id, replacing whatever was stored
  /// under it before, and returns it as it now reads. A collection that is not
  /// there yet belongs to whoever creates it; one that is can be written by
  /// its owner and the people it is shared with. Who it is shared with is only
  /// the owner's to write, and so is bringing back a collection that was deleted.
  ///
  /// What is in the collection is not written here and is not touched by writing
  /// here: an entry is a resource of its own, so a collection is created empty
  /// and filled afterwards.
  ///
  /// Writing a collection that had been deleted brings it back, empty: a client that
  /// still has it and edits it is saying it should exist.
  ///
  /// Requires the `score_viewer` role. A collection names scores but changes
  /// nothing about them, so building one asks no more of a user than reading the
  /// scores in it.
  ///
  ///
  /// Security:
  /// - OAuth2: An access token of the OIDC provider the server is configured against, sent as
  /// `Authorization: Bearer {token}`.
  ///
  ///   Required scopes: score_viewer, score_editor
  /// [collectionId] The id the collection is stored under.
  /// [correlationId] An id a caller ties its own requests together with. The server logs the
  /// request under it and answers a failure with it as the `instance` of the
  /// problem, so that reporting a failure is enough to find it. A caller that
  /// sends nothing, or sends something that is not a uuid, is given one.
  ///
  _i14.Future<_i15.TonikResult<_i19.PutCollectionResponse, _i17.Response>>
  putCollection({
    required _i20.WriteCollection body,
    required _i14.String collectionId,
    _i14.String? correlationId,
    _i15.TonikCancellation? cancellation,
  }) async => this._putCollection(
    body: body,
    collectionId: collectionId,
    correlationId: correlationId,
    cancellation: cancellation,
  );

  /// Delete a collection, and if asked for, the scores in it.
  /// Deletes the collection: its pieces, its shares and how anybody reads them
  /// are removed. Its id is kept, with when it was deleted and its owner, and it
  /// keeps turning up in everybody's change windows as nothing but its id and
  /// `deleted_at`, so that a client holding a copy learns that it is gone.
  /// Fetching it by id answers 404.
  ///
  /// With `With-Scores=true`, the scores in it are deleted too, in the same go: a
  /// book is often uploaded for itself, and wanted gone the same way. Each is
  /// deleted as `DELETE /scores/{scoreId}` would, for everybody, except the ones
  /// that are also in a set or in another collection, whoever's that is: those
  /// are kept, since nothing is taken out of one behind its owner's back. The
  /// answer is then 200, saying which scores were deleted and which were kept.
  /// Either the collection and every score that can go are deleted, or nothing
  /// is.
  ///
  /// Only the owner of a collection can delete it. A collection that is not
  /// there, already deleted, or not the caller's is answered the same way.
  ///
  /// Requires the `score_viewer` role, and with `With-Scores=true` the
  /// `score_editor` role as well: deleting scores is the editor's, whichever
  /// way they are deleted. Without it the answer is 403 and nothing is deleted.
  ///
  ///
  /// Security:
  /// - OAuth2: An access token of the OIDC provider the server is configured against, sent as
  /// `Authorization: Bearer {token}`.
  ///
  ///   Required scopes: score_viewer, score_editor
  /// [collectionId] The id the collection is stored under.
  /// [withScores] Whether the scores in the set or collection are deleted along with it.
  /// Without it, or with `false`, the scores stay where they are, and only the set
  /// or collection is deleted.
  ///
  /// [correlationId] An id a caller ties its own requests together with. The server logs the
  /// request under it and answers a failure with it as the `instance` of the
  /// problem, so that reporting a failure is enough to find it. A caller that
  /// sends nothing, or sends something that is not a uuid, is given one.
  ///
  ///
  /// Parameter examples:
  /// [withScores]:
  /// **Example**:
  /// ```json
  /// true
  /// ```
  _i14.Future<_i15.TonikResult<_i21.DeleteCollectionResponse, _i17.Response>>
  deleteCollection({
    required _i14.String collectionId,
    _i14.bool withScores = _i5.DeleteCollection.withScoresDefault,
    _i14.String? correlationId,
    _i15.TonikCancellation? cancellation,
  }) async => this._deleteCollection(
    collectionId: collectionId,
    withScores: withScores,
    correlationId: correlationId,
    cancellation: cancellation,
  );

  /// Make a collection one of your favourites.
  /// Marks the collection as a favourite of the caller's. A favourite is the caller's
  /// alone: it changes nothing for anybody else, and nobody else is told.
  /// Everybody can read a collection, so everybody can mark any of them.
  ///
  /// The collection is last changed for the caller at the moment this is
  /// written, so that it reaches their other devices, and for nobody else.
  ///
  /// One that is a favourite already is answered the same way.
  ///
  /// Requires the `score_viewer` role.
  ///
  ///
  /// Security:
  /// - OAuth2: An access token of the OIDC provider the server is configured against, sent as
  /// `Authorization: Bearer {token}`.
  ///
  ///   Required scopes: score_viewer, score_editor
  /// [collectionId] The id the collection is stored under.
  /// [correlationId] An id a caller ties its own requests together with. The server logs the
  /// request under it and answers a failure with it as the `instance` of the
  /// problem, so that reporting a failure is enough to find it. A caller that
  /// sends nothing, or sends something that is not a uuid, is given one.
  ///
  _i14.Future<
    _i15.TonikResult<_i22.PutCollectionFavouriteResponse, _i17.Response>
  >
  putCollectionFavourite({
    required _i14.String collectionId,
    _i14.String? correlationId,
    _i15.TonikCancellation? cancellation,
  }) async => this._putCollectionFavourite(
    collectionId: collectionId,
    correlationId: correlationId,
    cancellation: cancellation,
  );

  /// Make a collection no longer one of your favourites.
  /// The collection is not a favourite of the caller's any more. The collection itself stays
  /// as it is, and so do the favourites of everybody else. It reaches the
  /// caller's other devices the way marking it does.
  ///
  /// One that was not a favourite is answered the same way.
  ///
  /// Requires the `score_viewer` role.
  ///
  ///
  /// Security:
  /// - OAuth2: An access token of the OIDC provider the server is configured against, sent as
  /// `Authorization: Bearer {token}`.
  ///
  ///   Required scopes: score_viewer, score_editor
  /// [collectionId] The id the collection is stored under.
  /// [correlationId] An id a caller ties its own requests together with. The server logs the
  /// request under it and answers a failure with it as the `instance` of the
  /// problem, so that reporting a failure is enough to find it. A caller that
  /// sends nothing, or sends something that is not a uuid, is given one.
  ///
  _i14.Future<
    _i15.TonikResult<_i23.DeleteCollectionFavouriteResponse, _i17.Response>
  >
  deleteCollectionFavourite({
    required _i14.String collectionId,
    _i14.String? correlationId,
    _i15.TonikCancellation? cancellation,
  }) async => this._deleteCollectionFavourite(
    collectionId: collectionId,
    correlationId: correlationId,
    cancellation: cancellation,
  );

  /// Fetch the cover art of a collection.
  /// Returns the image, in the media type it was uploaded in, with an `ETag`
  /// that names it: the same tag is the same image. A caller that sends the tag
  /// of the copy it has in `If-None-Match` is answered `304 Not Modified`, with
  /// no body, while that is still the cover — which is what lets a client check
  /// its copy without downloading it again.
  ///
  /// Everybody can read a collection, and its cover with it. Whether there is
  /// one is in the collection's `has_cover`; a collection without one is answered
  /// with `collection_cover_not_found`.
  ///
  /// Requires the `score_viewer` role.
  ///
  ///
  /// Security:
  /// - OAuth2: An access token of the OIDC provider the server is configured against, sent as
  /// `Authorization: Bearer {token}`.
  ///
  ///   Required scopes: score_viewer, score_editor
  /// [collectionId] The id the collection is stored under.
  /// [correlationId] An id a caller ties its own requests together with. The server logs the
  /// request under it and answers a failure with it as the `instance` of the
  /// problem, so that reporting a failure is enough to find it. A caller that
  /// sends nothing, or sends something that is not a uuid, is given one.
  ///
  /// [ifNoneMatch] The entity tags of the representations the caller already has, as RFC 9110
  /// writes them: quoted, separated by commas, `*` for any at all. An operation
  /// that honours it answers `304 Not Modified` with no body when what it would
  /// send has one of these tags, so a client that kept a picture asks whether it
  /// is still the right one without fetching it again.
  ///
  _i14.Future<_i15.TonikResult<_i24.GetCollectionCoverResponse, _i17.Response>>
  getCollectionCover({
    required _i14.String collectionId,
    _i14.String? correlationId,
    _i14.String? ifNoneMatch,
    _i15.TonikCancellation? cancellation,
  }) async => this._getCollectionCover(
    collectionId: collectionId,
    correlationId: correlationId,
    ifNoneMatch: ifNoneMatch,
    cancellation: cancellation,
  );

  /// Give a collection cover art, or replace it.
  /// Stores the image as the collection's cover, replacing whatever cover it
  /// had, and answers with the `ETag` it is served under from now on — so the
  /// client that uploaded it can keep its copy without downloading it.
  ///
  /// A cover is a PNG or a JPEG — what a phone camera and a scanner write — of at
  /// most 8 MiB and at most 8192 pixels on either side, which is any photo a
  /// phone takes of a book. The image is read before it is stored: a body that
  /// is not an image of the media type it was sent as is refused with
  /// `invalid_collection_cover`, a larger one with `request_body_too_large`, and
  /// any other media type with `unsupported_media_type`.
  ///
  /// The owner of a collection and the people it is shared with can change its
  /// cover. The collection counts
  /// as changed, so that everyone hears about the new cover at their next sync.
  ///
  /// Requires the `score_viewer` role.
  ///
  ///
  /// Security:
  /// - OAuth2: An access token of the OIDC provider the server is configured against, sent as
  /// `Authorization: Bearer {token}`.
  ///
  ///   Required scopes: score_viewer, score_editor
  /// [collectionId] The id the collection is stored under.
  /// [correlationId] An id a caller ties its own requests together with. The server logs the
  /// request under it and answers a failure with it as the `instance` of the
  /// problem, so that reporting a failure is enough to find it. A caller that
  /// sends nothing, or sends something that is not a uuid, is given one.
  ///
  _i14.Future<_i15.TonikResult<_i25.PutCollectionCoverResponse, _i17.Response>>
  putCollectionCover({
    required _i26.CollectionsCollectionIdCoverPutBodyRequestBody body,
    required _i14.String collectionId,
    _i14.String? correlationId,
    _i15.TonikCancellation? cancellation,
  }) async => this._putCollectionCover(
    body: body,
    collectionId: collectionId,
    correlationId: correlationId,
    cancellation: cancellation,
  );

  /// Take the cover art off a collection.
  /// Removes the collection's cover. A collection that has no cover is answered
  /// the same way: what the caller asked for is a collection without a cover,
  /// and that is what there is.
  ///
  /// The owner of a collection and the people it is shared with can take its
  /// cover off. The collection
  /// counts as changed when there was a cover to take off, so that everyone
  /// hears about it at their next sync.
  ///
  /// Requires the `score_viewer` role.
  ///
  ///
  /// Security:
  /// - OAuth2: An access token of the OIDC provider the server is configured against, sent as
  /// `Authorization: Bearer {token}`.
  ///
  ///   Required scopes: score_viewer, score_editor
  /// [collectionId] The id the collection is stored under.
  /// [correlationId] An id a caller ties its own requests together with. The server logs the
  /// request under it and answers a failure with it as the `instance` of the
  /// problem, so that reporting a failure is enough to find it. A caller that
  /// sends nothing, or sends something that is not a uuid, is given one.
  ///
  _i14.Future<
    _i15.TonikResult<_i27.DeleteCollectionCoverResponse, _i17.Response>
  >
  deleteCollectionCover({
    required _i14.String collectionId,
    _i14.String? correlationId,
    _i15.TonikCancellation? cancellation,
  }) async => this._deleteCollectionCover(
    collectionId: collectionId,
    correlationId: correlationId,
    cancellation: cancellation,
  );

  /// Put one piece into a collection, or change what the group does with it.
  /// Stores the entry under the given id and returns it as it now reads,
  /// including how the caller looks at it.
  ///
  /// A collection holds a piece once. An entry naming a score that is already in
  /// the collection under a different entry is refused, and the refusal names the
  /// entry it is already in — a client that has just been told a piece is in the
  /// book wants that page, not a second copy of it. Writing the entry the score
  /// is already in is not that: it is saying what the group does with a piece the
  /// collection already has, which is what an entry is for.
  ///
  /// An entry without a `score_id` changes a piece that is in the collection. When
  /// it is not in there, because somebody took it out in the meantime, the answer
  /// is `collection_entry_not_found` and nothing is put in.
  ///
  /// An entry is its own resource because a collection is not rewritten to change
  /// one piece in it: a client that added a piece sends that piece, and a client
  /// that is catching up after a while offline sends what it changed rather than
  /// a collection that may have moved on without it.
  ///
  /// The id is the client's to name, which is what lets a player put a piece in
  /// and say how they read it before either has reached the server. An id that
  /// already belongs to an entry of another collection is refused rather than
  /// taken over: it would point this collection's entry at what another
  /// collection's players said about theirs.
  ///
  /// The owner of a collection and the people it is shared with can write its entries.
  /// How anybody reads one is not theirs to say: that is
  /// `/collections/{collectionId}/entries/{entryId}/view`, which everyone writes for
  /// themselves.
  ///
  /// Requires the `score_viewer` role.
  ///
  ///
  /// Security:
  /// - OAuth2: An access token of the OIDC provider the server is configured against, sent as
  /// `Authorization: Bearer {token}`.
  ///
  ///   Required scopes: score_viewer, score_editor
  /// [collectionId] The id the collection is stored under.
  /// [entryId] The entry of the set, as it was given back by a read of the set.
  /// [correlationId] An id a caller ties its own requests together with. The server logs the
  /// request under it and answers a failure with it as the `instance` of the
  /// problem, so that reporting a failure is enough to find it. A caller that
  /// sends nothing, or sends something that is not a uuid, is given one.
  ///
  _i14.Future<_i15.TonikResult<_i28.PutCollectionEntryResponse, _i17.Response>>
  putCollectionEntry({
    required _i29.WriteCollectionEntry body,
    required _i14.String collectionId,
    required _i14.String entryId,
    _i14.String? correlationId,
    _i15.TonikCancellation? cancellation,
  }) async => this._putCollectionEntry(
    body: body,
    collectionId: collectionId,
    entryId: entryId,
    correlationId: correlationId,
    cancellation: cancellation,
  );

  /// Take one piece out of a collection.
  /// Removes the entry. What every player said about how they look at it goes
  /// with it: it was about a piece that is no longer in the collection.
  ///
  /// Unlike a collection, an entry is removed rather than kept as a headstone. A
  /// client that is holding a copy learns it is gone from the collection it is
  /// in, which it reads whole.
  ///
  /// The owner of a collection and the people it is shared with can take an entry out
  /// of it. An entry that is not there, and one that is not in the collection that was
  /// named, are answered the same way.
  ///
  /// Requires the `score_viewer` role.
  ///
  ///
  /// Security:
  /// - OAuth2: An access token of the OIDC provider the server is configured against, sent as
  /// `Authorization: Bearer {token}`.
  ///
  ///   Required scopes: score_viewer, score_editor
  /// [collectionId] The id the collection is stored under.
  /// [entryId] The entry of the set, as it was given back by a read of the set.
  /// [correlationId] An id a caller ties its own requests together with. The server logs the
  /// request under it and answers a failure with it as the `instance` of the
  /// problem, so that reporting a failure is enough to find it. A caller that
  /// sends nothing, or sends something that is not a uuid, is given one.
  ///
  _i14.Future<
    _i15.TonikResult<_i30.DeleteCollectionEntryResponse, _i17.Response>
  >
  deleteCollectionEntry({
    required _i14.String collectionId,
    required _i14.String entryId,
    _i14.String? correlationId,
    _i15.TonikCancellation? cancellation,
  }) async => this._deleteCollectionEntry(
    collectionId: collectionId,
    entryId: entryId,
    correlationId: correlationId,
    cancellation: cancellation,
  );

  /// Say how you look at one entry of a collection.
  /// Stores the caller's own view of this entry, replacing whatever they had said
  /// before, and returns it as it now reads.
  ///
  /// Everybody can read a collection, and so write their own view of its entries:
  /// it says nothing about the collection and changes nothing anybody else sees,
  /// so it asks no more of a player than reading the collection does. Being the
  /// owner is neither needed nor enough to write somebody else's — there is no
  /// way to write a view that is not your own.
  ///
  /// An entry that is not in the collection named is answered the same way as one
  /// that is not there at all.
  ///
  /// Requires the `score_viewer` role.
  ///
  ///
  /// Security:
  /// - OAuth2: An access token of the OIDC provider the server is configured against, sent as
  /// `Authorization: Bearer {token}`.
  ///
  ///   Required scopes: score_viewer, score_editor
  /// [collectionId] The id the collection is stored under.
  /// [entryId] The entry of the set, as it was given back by a read of the set.
  /// [correlationId] An id a caller ties its own requests together with. The server logs the
  /// request under it and answers a failure with it as the `instance` of the
  /// problem, so that reporting a failure is enough to find it. A caller that
  /// sends nothing, or sends something that is not a uuid, is given one.
  ///
  _i14.Future<
    _i15.TonikResult<_i31.PutCollectionEntryViewResponse, _i17.Response>
  >
  putCollectionEntryView({
    required _i32.WriteEntryView body,
    required _i14.String collectionId,
    required _i14.String entryId,
    _i14.String? correlationId,
    _i15.TonikCancellation? cancellation,
  }) async => this._putCollectionEntryView(
    body: body,
    collectionId: collectionId,
    entryId: entryId,
    correlationId: correlationId,
    cancellation: cancellation,
  );
}
