// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i17;

import 'package:http/http.dart' as _i20;
import 'package:score_api/src/model/set_entry_annotations.dart' as _i35;
import 'package:score_api/src/model/write_entry_view.dart' as _i39;
import 'package:score_api/src/model/write_set.dart' as _i23;
import 'package:score_api/src/model/write_set_entry.dart' as _i32;
import 'package:score_api/src/operation/delete_set.dart' as _i5;
import 'package:score_api/src/operation/delete_set_entry.dart' as _i12;
import 'package:score_api/src/operation/delete_set_favourite.dart' as _i7;
import 'package:score_api/src/operation/delete_set_poster.dart' as _i10;
import 'package:score_api/src/operation/get_set.dart' as _i3;
import 'package:score_api/src/operation/get_set_entry_score.dart' as _i14;
import 'package:score_api/src/operation/get_set_poster.dart' as _i8;
import 'package:score_api/src/operation/list_sets.dart' as _i2;
import 'package:score_api/src/operation/put_set.dart' as _i4;
import 'package:score_api/src/operation/put_set_entry.dart' as _i11;
import 'package:score_api/src/operation/put_set_entry_annotations.dart' as _i13;
import 'package:score_api/src/operation/put_set_entry_score.dart' as _i15;
import 'package:score_api/src/operation/put_set_entry_view.dart' as _i16;
import 'package:score_api/src/operation/put_set_favourite.dart' as _i6;
import 'package:score_api/src/operation/put_set_poster.dart' as _i9;
import 'package:score_api/src/request_body/sets_set_id_poster_put_body_request_body.dart'
    as _i29;
import 'package:score_api/src/response_wrapper/delete_set_entry_response.dart'
    as _i33;
import 'package:score_api/src/response_wrapper/delete_set_favourite_response.dart'
    as _i26;
import 'package:score_api/src/response_wrapper/delete_set_poster_response.dart'
    as _i30;
import 'package:score_api/src/response_wrapper/delete_set_response.dart'
    as _i24;
import 'package:score_api/src/response_wrapper/get_set_entry_score_response.dart'
    as _i36;
import 'package:score_api/src/response_wrapper/get_set_poster_response.dart'
    as _i27;
import 'package:score_api/src/response_wrapper/get_set_response.dart' as _i21;
import 'package:score_api/src/response_wrapper/list_sets_response.dart' as _i19;
import 'package:score_api/src/response_wrapper/put_set_entry_annotations_response.dart'
    as _i34;
import 'package:score_api/src/response_wrapper/put_set_entry_response.dart'
    as _i31;
import 'package:score_api/src/response_wrapper/put_set_entry_score_response.dart'
    as _i37;
import 'package:score_api/src/response_wrapper/put_set_entry_view_response.dart'
    as _i38;
import 'package:score_api/src/response_wrapper/put_set_favourite_response.dart'
    as _i25;
import 'package:score_api/src/response_wrapper/put_set_poster_response.dart'
    as _i28;
import 'package:score_api/src/response_wrapper/put_set_response.dart' as _i22;
import 'package:score_api/src/server/server.dart' as _i1;
import 'package:tonik_util/tonik_util.dart' as _i18;

/// The ordered lists of scores a gig is played from.
class SetsApi {
  SetsApi(_i1.Server server)
    : _listSets = _i2.ListSets(server.baseUrl, () => server.client),
      _getSet = _i3.GetSet(server.baseUrl, () => server.client),
      _putSet = _i4.PutSet(server.baseUrl, () => server.client),
      _deleteSet = _i5.DeleteSet(server.baseUrl, () => server.client),
      _putSetFavourite = _i6.PutSetFavourite(
        server.baseUrl,
        () => server.client,
      ),
      _deleteSetFavourite = _i7.DeleteSetFavourite(
        server.baseUrl,
        () => server.client,
      ),
      _getSetPoster = _i8.GetSetPoster(server.baseUrl, () => server.client),
      _putSetPoster = _i9.PutSetPoster(server.baseUrl, () => server.client),
      _deleteSetPoster = _i10.DeleteSetPoster(
        server.baseUrl,
        () => server.client,
      ),
      _putSetEntry = _i11.PutSetEntry(server.baseUrl, () => server.client),
      _deleteSetEntry = _i12.DeleteSetEntry(
        server.baseUrl,
        () => server.client,
      ),
      _putSetEntryAnnotations = _i13.PutSetEntryAnnotations(
        server.baseUrl,
        () => server.client,
      ),
      _getSetEntryScore = _i14.GetSetEntryScore(
        server.baseUrl,
        () => server.client,
      ),
      _putSetEntryScore = _i15.PutSetEntryScore(
        server.baseUrl,
        () => server.client,
      ),
      _putSetEntryView = _i16.PutSetEntryView(
        server.baseUrl,
        () => server.client,
      );

  final _i2.ListSets _listSets;

  final _i3.GetSet _getSet;

  final _i4.PutSet _putSet;

  final _i5.DeleteSet _deleteSet;

  final _i6.PutSetFavourite _putSetFavourite;

  final _i7.DeleteSetFavourite _deleteSetFavourite;

  final _i8.GetSetPoster _getSetPoster;

  final _i9.PutSetPoster _putSetPoster;

  final _i10.DeleteSetPoster _deleteSetPoster;

  final _i11.PutSetEntry _putSetEntry;

  final _i12.DeleteSetEntry _deleteSetEntry;

  final _i13.PutSetEntryAnnotations _putSetEntryAnnotations;

  final _i14.GetSetEntryScore _getSetEntryScore;

  final _i15.PutSetEntryScore _putSetEntryScore;

  final _i16.PutSetEntryView _putSetEntryView;

  /// List the sets that changed within a window.
  /// Returns every set the caller owns or that is shared with them whose last
  /// change falls within the given window, most recently changed first. Both
  /// ends of the window are inclusive and both are required: a client
  /// synchronises by asking for everything since the moment it last asked.
  ///
  /// Sets that were deleted within the window are returned too, as nothing but
  /// their id and `deleted_at`, so that a client holding a copy learns that it
  /// is gone rather than syncing it back.
  ///
  /// Requires the `score_viewer` role. A set names scores but changes nothing
  /// about them, so keeping one asks no more of a user than reading the scores
  /// in it.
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
  _i17.Future<_i18.TonikResult<_i19.ListSetsResponse, _i20.Response>> listSets({
    required _i17.DateTime changesSince,
    required _i17.DateTime changesUntil,
    _i17.String? correlationId,
    _i18.TonikCancellation? cancellation,
  }) async => this._listSets(
    changesSince: changesSince,
    changesUntil: changesUntil,
    correlationId: correlationId,
    cancellation: cancellation,
  );

  /// Fetch a single set.
  /// Returns the set, whether the caller owns it or it is shared with them.
  /// `is_owner` says which of the two it is, and `shared_with` is only filled in
  /// for the owner.
  ///
  /// Requires the `score_viewer` role.
  ///
  ///
  /// Security:
  /// - OAuth2: An access token of the OIDC provider the server is configured against, sent as
  /// `Authorization: Bearer {token}`.
  ///
  ///   Required scopes: score_viewer, score_editor
  /// [setId] The id the set is stored under.
  /// [correlationId] An id a caller ties its own requests together with. The server logs the
  /// request under it and answers a failure with it as the `instance` of the
  /// problem, so that reporting a failure is enough to find it. A caller that
  /// sends nothing, or sends something that is not a uuid, is given one.
  ///
  _i17.Future<_i18.TonikResult<_i21.GetSetResponse, _i20.Response>> getSet({
    required _i17.String setId,
    _i17.String? correlationId,
    _i18.TonikCancellation? cancellation,
  }) async => this._getSet(
    setId: setId,
    correlationId: correlationId,
    cancellation: cancellation,
  );

  /// Create or replace a set.
  /// Stores the set under the given id, replacing whatever was stored under it
  /// before, and returns it as it now reads. A set that is not there yet belongs
  /// to whoever creates it; one that is can only be written by its owner.
  ///
  /// Writing a set that had been deleted brings it back, empty: a client that still has
  /// it and edits it is saying it should exist.
  ///
  /// Requires the `score_viewer` role. A set names scores but changes nothing
  /// about them, so building one asks no more of a user than reading the scores
  /// in it.
  ///
  ///
  /// Security:
  /// - OAuth2: An access token of the OIDC provider the server is configured against, sent as
  /// `Authorization: Bearer {token}`.
  ///
  ///   Required scopes: score_viewer, score_editor
  /// [setId] The id the set is stored under.
  /// [correlationId] An id a caller ties its own requests together with. The server logs the
  /// request under it and answers a failure with it as the `instance` of the
  /// problem, so that reporting a failure is enough to find it. A caller that
  /// sends nothing, or sends something that is not a uuid, is given one.
  ///
  _i17.Future<_i18.TonikResult<_i22.PutSetResponse, _i20.Response>> putSet({
    required _i23.WriteSet body,
    required _i17.String setId,
    _i17.String? correlationId,
    _i18.TonikCancellation? cancellation,
  }) async => this._putSet(
    body: body,
    setId: setId,
    correlationId: correlationId,
    cancellation: cancellation,
  );

  /// Delete a set, and if asked for, the scores in it.
  /// Deletes the set: its entries, its shares and how anybody reads them are
  /// removed. Its id is kept, with when it was deleted, its owner and who it was
  /// shared with, and it keeps turning up in their change windows as nothing
  /// but its id and `deleted_at`, so that a client holding a copy learns that
  /// it is gone. Fetching it by id answers 404.
  ///
  /// With `With-Scores=true`, the scores in it are deleted too, in the same go:
  /// the music of a one-off gig is often uploaded for it, and wanted gone with
  /// it. Each is deleted as `DELETE /scores/{scoreId}` would, for everybody,
  /// except the ones that are also in another set or in a collection, whoever's
  /// that is: those are kept, since nothing is taken out of one behind its
  /// owner's back. An entry that is on paper has no score to delete. The answer
  /// is then 200, saying which scores were deleted and which were kept. Either
  /// the set and every score that can go are deleted, or nothing is.
  ///
  /// Only the owner of a set can delete it. A set that is not there, already
  /// deleted, or not the caller's is answered the same way.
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
  /// [setId] The id the set is stored under.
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
  _i17.Future<_i18.TonikResult<_i24.DeleteSetResponse, _i20.Response>>
  deleteSet({
    required _i17.String setId,
    _i17.bool withScores = _i5.DeleteSet.withScoresDefault,
    _i17.String? correlationId,
    _i18.TonikCancellation? cancellation,
  }) async => this._deleteSet(
    setId: setId,
    withScores: withScores,
    correlationId: correlationId,
    cancellation: cancellation,
  );

  /// Make a set one of your favourites.
  /// Marks the set as a favourite of the caller's. A favourite is the caller's
  /// alone: it changes nothing for anybody else, and nobody else is told.
  /// A set the caller cannot read is answered as one that is not there.
  ///
  /// The set is last changed for the caller at the moment this is written, so
  /// that it reaches their other devices, and for nobody else.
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
  /// [setId] The id the set is stored under.
  /// [correlationId] An id a caller ties its own requests together with. The server logs the
  /// request under it and answers a failure with it as the `instance` of the
  /// problem, so that reporting a failure is enough to find it. A caller that
  /// sends nothing, or sends something that is not a uuid, is given one.
  ///
  _i17.Future<_i18.TonikResult<_i25.PutSetFavouriteResponse, _i20.Response>>
  putSetFavourite({
    required _i17.String setId,
    _i17.String? correlationId,
    _i18.TonikCancellation? cancellation,
  }) async => this._putSetFavourite(
    setId: setId,
    correlationId: correlationId,
    cancellation: cancellation,
  );

  /// Make a set no longer one of your favourites.
  /// The set is not a favourite of the caller's any more. The set itself stays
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
  /// [setId] The id the set is stored under.
  /// [correlationId] An id a caller ties its own requests together with. The server logs the
  /// request under it and answers a failure with it as the `instance` of the
  /// problem, so that reporting a failure is enough to find it. A caller that
  /// sends nothing, or sends something that is not a uuid, is given one.
  ///
  _i17.Future<_i18.TonikResult<_i26.DeleteSetFavouriteResponse, _i20.Response>>
  deleteSetFavourite({
    required _i17.String setId,
    _i17.String? correlationId,
    _i18.TonikCancellation? cancellation,
  }) async => this._deleteSetFavourite(
    setId: setId,
    correlationId: correlationId,
    cancellation: cancellation,
  );

  /// Fetch the poster of a set.
  /// Returns the picture, in the media type it was uploaded in, with its entity
  /// tag in `ETag`.
  ///
  /// The set says only whether it has a poster. A client that kept the picture
  /// sends the tag it was given in `If-None-Match`, and is answered
  /// `304 Not Modified` with nothing in it while that is still the poster: the
  /// picture is fetched once per poster rather than once per sync. A set changes
  /// whenever its poster does, so a client only has to ask after the sets whose
  /// `last_changed_at` moved.
  ///
  /// Everyone who can read the set can read its poster: it is what the gig
  /// looks like on the wall, and the band is playing it.
  ///
  /// A set that is not there, or that the caller cannot read, is
  /// `set_not_found`; a set that has no poster is `set_poster_not_found`.
  ///
  /// Requires the `score_viewer` role.
  ///
  ///
  /// Security:
  /// - OAuth2: An access token of the OIDC provider the server is configured against, sent as
  /// `Authorization: Bearer {token}`.
  ///
  ///   Required scopes: score_viewer, score_editor
  /// [setId] The id the set is stored under.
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
  _i17.Future<_i18.TonikResult<_i27.GetSetPosterResponse, _i20.Response>>
  getSetPoster({
    required _i17.String setId,
    _i17.String? correlationId,
    _i17.String? ifNoneMatch,
    _i18.TonikCancellation? cancellation,
  }) async => this._getSetPoster(
    setId: setId,
    correlationId: correlationId,
    ifNoneMatch: ifNoneMatch,
    cancellation: cancellation,
  );

  /// Put up a poster for a set, or replace it.
  /// Stores the picture as the poster of the set, replacing the one it had, and
  /// answers with nothing but its entity tag in `ETag`, which is what a client
  /// keeps the picture it sent under. The set counts as changed, so that
  /// everyone it is shared with hears about the new poster at their next sync.
  ///
  /// A poster is a JPEG, a PNG or a WebP, sent as what it is: the body has to be
  /// a picture of the type its `Content-Type` names, and it has to be one that
  /// can be read, or it is refused as `invalid_set_poster` with a `reason`.
  /// Anything else — a GIF, a PDF, a HEIC straight off a phone — is
  /// `unsupported_media_type`.
  ///
  /// There are two bounds, and both are there for whoever opens the set rather
  /// than for the server. A poster is at most 10 MiB, which is more than any
  /// photo a phone takes or any poster exported for print at a sensible
  /// resolution needs, and larger is `request_body_too_large` with `maxBytes`.
  /// It is at most 8192 pixels on either side, since a picture is drawn from
  /// every pixel it has, whatever its file size: a small file can unpack into
  /// more memory than a phone on a stand has to spare.
  ///
  /// Only the owner of a set can put up its poster: what the gig is, is the
  /// set, and the set is theirs. A set has to exist before it can have a
  /// poster; writing one for a set that is not there is `set_not_found`.
  ///
  /// Requires the `score_viewer` role.
  ///
  ///
  /// Security:
  /// - OAuth2: An access token of the OIDC provider the server is configured against, sent as
  /// `Authorization: Bearer {token}`.
  ///
  ///   Required scopes: score_viewer, score_editor
  /// [setId] The id the set is stored under.
  /// [correlationId] An id a caller ties its own requests together with. The server logs the
  /// request under it and answers a failure with it as the `instance` of the
  /// problem, so that reporting a failure is enough to find it. A caller that
  /// sends nothing, or sends something that is not a uuid, is given one.
  ///
  _i17.Future<_i18.TonikResult<_i28.PutSetPosterResponse, _i20.Response>>
  putSetPoster({
    required _i29.SetsSetIdPosterPutBodyRequestBody body,
    required _i17.String setId,
    _i17.String? correlationId,
    _i18.TonikCancellation? cancellation,
  }) async => this._putSetPoster(
    body: body,
    setId: setId,
    correlationId: correlationId,
    cancellation: cancellation,
  );

  /// Take the poster of a set down.
  /// Removes the poster, so that the set has none. The set counts as changed,
  /// so that everyone it is shared with stops seeing it at their next sync.
  ///
  /// A set that already has no poster is answered the same way: what the caller
  /// wanted is a set without a poster, and that is what there is.
  ///
  /// Only the owner of a set can take its poster down.
  ///
  /// Requires the `score_viewer` role.
  ///
  ///
  /// Security:
  /// - OAuth2: An access token of the OIDC provider the server is configured against, sent as
  /// `Authorization: Bearer {token}`.
  ///
  ///   Required scopes: score_viewer, score_editor
  /// [setId] The id the set is stored under.
  /// [correlationId] An id a caller ties its own requests together with. The server logs the
  /// request under it and answers a failure with it as the `instance` of the
  /// problem, so that reporting a failure is enough to find it. A caller that
  /// sends nothing, or sends something that is not a uuid, is given one.
  ///
  _i17.Future<_i18.TonikResult<_i30.DeleteSetPosterResponse, _i20.Response>>
  deleteSetPoster({
    required _i17.String setId,
    _i17.String? correlationId,
    _i18.TonikCancellation? cancellation,
  }) async => this._deleteSetPoster(
    setId: setId,
    correlationId: correlationId,
    cancellation: cancellation,
  );

  /// Put one score into a set, or change how it is played.
  /// Stores the entry under the given id and returns it as it now reads,
  /// including where in the running order it ended up and how the caller looks
  /// at it.
  ///
  /// An entry is its own resource because a set is not rewritten to change one
  /// song in it: a client that added a song sends that song, and a client that
  /// is catching up after a gig it spent offline sends the songs it changed
  /// rather than a running order that may have moved on without it.
  ///
  /// The id is the client's to name, and naming it is what lets a player say how
  /// they read a song before either has reached the server. An id that already
  /// belongs to an entry of another set is refused rather than taken over: it
  /// would point this set's entry at what another set's players said about
  /// theirs.
  ///
  /// Only the owner of a set can write its entries: what the band plays is the
  /// set, and the set is theirs. How anybody reads it is not — that is
  /// `/sets/{setId}/entries/{entryId}/view`, which everyone the set is shared
  /// with writes for themselves.
  ///
  /// Requires the `score_viewer` role.
  ///
  ///
  /// Security:
  /// - OAuth2: An access token of the OIDC provider the server is configured against, sent as
  /// `Authorization: Bearer {token}`.
  ///
  ///   Required scopes: score_viewer, score_editor
  /// [setId] The id the set is stored under.
  /// [entryId] The entry of the set, as it was given back by a read of the set.
  /// [correlationId] An id a caller ties its own requests together with. The server logs the
  /// request under it and answers a failure with it as the `instance` of the
  /// problem, so that reporting a failure is enough to find it. A caller that
  /// sends nothing, or sends something that is not a uuid, is given one.
  ///
  _i17.Future<_i18.TonikResult<_i31.PutSetEntryResponse, _i20.Response>>
  putSetEntry({
    required _i32.WriteSetEntry body,
    required _i17.String setId,
    required _i17.String entryId,
    _i17.String? correlationId,
    _i18.TonikCancellation? cancellation,
  }) async => this._putSetEntry(
    body: body,
    setId: setId,
    entryId: entryId,
    correlationId: correlationId,
    cancellation: cancellation,
  );

  /// Take one score out of a set.
  /// Removes the entry and closes the running order up around it. What every
  /// player said about how they look at it goes with it: it was about a song
  /// that is no longer played.
  ///
  /// Unlike a set, an entry is removed rather than kept as a headstone. A client
  /// that is holding a copy learns it is gone from the set it is in, which it
  /// reads whole.
  ///
  /// Only the owner of a set can take an entry out of it. An entry that is not
  /// there, is not in the set that was named, or is in a set the caller cannot
  /// read, are all answered the same way.
  ///
  /// Requires the `score_viewer` role.
  ///
  ///
  /// Security:
  /// - OAuth2: An access token of the OIDC provider the server is configured against, sent as
  /// `Authorization: Bearer {token}`.
  ///
  ///   Required scopes: score_viewer, score_editor
  /// [setId] The id the set is stored under.
  /// [entryId] The entry of the set, as it was given back by a read of the set.
  /// [correlationId] An id a caller ties its own requests together with. The server logs the
  /// request under it and answers a failure with it as the `instance` of the
  /// problem, so that reporting a failure is enough to find it. A caller that
  /// sends nothing, or sends something that is not a uuid, is given one.
  ///
  _i17.Future<_i18.TonikResult<_i33.DeleteSetEntryResponse, _i20.Response>>
  deleteSetEntry({
    required _i17.String setId,
    required _i17.String entryId,
    _i17.String? correlationId,
    _i18.TonikCancellation? cancellation,
  }) async => this._deleteSetEntry(
    setId: setId,
    entryId: entryId,
    correlationId: correlationId,
    cancellation: cancellation,
  );

  /// Say what you have pencilled on one entry of a set.
  /// Stores what the caller has drawn on the music of this entry, replacing
  /// whatever they had drawn before, and returns it as it now reads. Without
  /// strokes, everything they drew is erased.
  ///
  /// Anyone who can read the set can draw on their own copy of its music: it
  /// changes nothing anybody else sees, so it asks no more of a player than
  /// reading the set does.
  ///
  /// A set the caller cannot read, and an entry that is not in the set named, are
  /// answered the same way as one that is not there at all.
  ///
  /// Requires the `score_viewer` role.
  ///
  ///
  /// Security:
  /// - OAuth2: An access token of the OIDC provider the server is configured against, sent as
  /// `Authorization: Bearer {token}`.
  ///
  ///   Required scopes: score_viewer, score_editor
  /// [setId] The id the set is stored under.
  /// [entryId] The entry of the set, as it was given back by a read of the set.
  /// [correlationId] An id a caller ties its own requests together with. The server logs the
  /// request under it and answers a failure with it as the `instance` of the
  /// problem, so that reporting a failure is enough to find it. A caller that
  /// sends nothing, or sends something that is not a uuid, is given one.
  ///
  _i17.Future<
    _i18.TonikResult<_i34.PutSetEntryAnnotationsResponse, _i20.Response>
  >
  putSetEntryAnnotations({
    required _i35.SetEntryAnnotations body,
    required _i17.String setId,
    required _i17.String entryId,
    _i17.String? correlationId,
    _i18.TonikCancellation? cancellation,
  }) async => this._putSetEntryAnnotations(
    body: body,
    setId: setId,
    entryId: entryId,
    correlationId: correlationId,
    cancellation: cancellation,
  );

  /// Fetch the music of an entry as the set plays it.
  /// Returns the MusicXML document as it was when the score was put in the set,
  /// or when the owner of the set last updated it. Somebody changing the score in
  /// the library does not change it.
  ///
  /// A set the caller cannot read, an entry that is not in the set named, and an
  /// entry without a score are all answered the same way.
  ///
  /// Requires the `score_viewer` role.
  ///
  ///
  /// Security:
  /// - OAuth2: An access token of the OIDC provider the server is configured against, sent as
  /// `Authorization: Bearer {token}`.
  ///
  ///   Required scopes: score_viewer, score_editor
  /// [setId] The id the set is stored under.
  /// [entryId] The entry of the set, as it was given back by a read of the set.
  /// [correlationId] An id a caller ties its own requests together with. The server logs the
  /// request under it and answers a failure with it as the `instance` of the
  /// problem, so that reporting a failure is enough to find it. A caller that
  /// sends nothing, or sends something that is not a uuid, is given one.
  ///
  _i17.Future<_i18.TonikResult<_i36.GetSetEntryScoreResponse, _i20.Response>>
  getSetEntryScore({
    required _i17.String setId,
    required _i17.String entryId,
    _i17.String? correlationId,
    _i18.TonikCancellation? cancellation,
  }) async => this._getSetEntryScore(
    setId: setId,
    entryId: entryId,
    correlationId: correlationId,
    cancellation: cancellation,
  );

  /// Play the newest version of the score.
  /// Replaces the music of the entry by what the library has now, for everybody
  /// the set is shared with, and returns the entry as it now reads. The version
  /// it replaces is not kept. What the players said about how they look at it, and
  /// what they drew on it, stays.
  ///
  /// There is no body: which score it is, is in the entry. Doing it again without
  /// the score having changed changes nothing.
  ///
  /// Only the owner of a set can do it, as they say what the band plays.
  ///
  /// Requires the `score_viewer` role.
  ///
  ///
  /// Security:
  /// - OAuth2: An access token of the OIDC provider the server is configured against, sent as
  /// `Authorization: Bearer {token}`.
  ///
  ///   Required scopes: score_viewer, score_editor
  /// [setId] The id the set is stored under.
  /// [entryId] The entry of the set, as it was given back by a read of the set.
  /// [correlationId] An id a caller ties its own requests together with. The server logs the
  /// request under it and answers a failure with it as the `instance` of the
  /// problem, so that reporting a failure is enough to find it. A caller that
  /// sends nothing, or sends something that is not a uuid, is given one.
  ///
  _i17.Future<_i18.TonikResult<_i37.PutSetEntryScoreResponse, _i20.Response>>
  putSetEntryScore({
    required _i17.String setId,
    required _i17.String entryId,
    _i17.String? correlationId,
    _i18.TonikCancellation? cancellation,
  }) async => this._putSetEntryScore(
    setId: setId,
    entryId: entryId,
    correlationId: correlationId,
    cancellation: cancellation,
  );

  /// Say how you look at one entry of a set.
  /// Stores the caller's own view of this entry, replacing whatever they had
  /// said before, and returns it as it now reads.
  ///
  /// Anyone who can read the set can write their own view of its entries: it
  /// says nothing about the set and changes nothing anybody else sees, so it
  /// asks no more of a player than reading the set does. Being the owner is
  /// neither needed nor enough to write somebody else's — there is no way to
  /// write a view that is not your own.
  ///
  /// A set the caller cannot read, and an entry that is not in the set named, are
  /// answered the same way as one that is not there at all.
  ///
  /// Requires the `score_viewer` role.
  ///
  ///
  /// Security:
  /// - OAuth2: An access token of the OIDC provider the server is configured against, sent as
  /// `Authorization: Bearer {token}`.
  ///
  ///   Required scopes: score_viewer, score_editor
  /// [setId] The id the set is stored under.
  /// [entryId] The entry of the set, as it was given back by a read of the set.
  /// [correlationId] An id a caller ties its own requests together with. The server logs the
  /// request under it and answers a failure with it as the `instance` of the
  /// problem, so that reporting a failure is enough to find it. A caller that
  /// sends nothing, or sends something that is not a uuid, is given one.
  ///
  _i17.Future<_i18.TonikResult<_i38.PutSetEntryViewResponse, _i20.Response>>
  putSetEntryView({
    required _i39.WriteEntryView body,
    required _i17.String setId,
    required _i17.String entryId,
    _i17.String? correlationId,
    _i18.TonikCancellation? cancellation,
  }) async => this._putSetEntryView(
    body: body,
    setId: setId,
    entryId: entryId,
    correlationId: correlationId,
    cancellation: cancellation,
  );
}
