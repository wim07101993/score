// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i11;

import 'package:http/http.dart' as _i14;
import 'package:score_api/src/model/write_score_metadata.dart' as _i24;
import 'package:score_api/src/operation/delete_score.dart' as _i7;
import 'package:score_api/src/operation/delete_score_favourite.dart' as _i9;
import 'package:score_api/src/operation/get_metadata_recalculation.dart' as _i4;
import 'package:score_api/src/operation/get_score.dart' as _i5;
import 'package:score_api/src/operation/list_scores.dart' as _i2;
import 'package:score_api/src/operation/put_score.dart' as _i6;
import 'package:score_api/src/operation/put_score_favourite.dart' as _i8;
import 'package:score_api/src/operation/put_score_metadata.dart' as _i10;
import 'package:score_api/src/operation/request_metadata_recalculation.dart'
    as _i3;
import 'package:score_api/src/request_body/scores_score_id_put_body_request_body.dart'
    as _i19;
import 'package:score_api/src/response_wrapper/delete_score_favourite_response.dart'
    as _i22;
import 'package:score_api/src/response_wrapper/delete_score_response.dart'
    as _i20;
import 'package:score_api/src/response_wrapper/get_metadata_recalculation_response.dart'
    as _i16;
import 'package:score_api/src/response_wrapper/get_score_response.dart' as _i17;
import 'package:score_api/src/response_wrapper/list_scores_response.dart'
    as _i13;
import 'package:score_api/src/response_wrapper/put_score_favourite_response.dart'
    as _i21;
import 'package:score_api/src/response_wrapper/put_score_metadata_response.dart'
    as _i23;
import 'package:score_api/src/response_wrapper/put_score_response.dart' as _i18;
import 'package:score_api/src/response_wrapper/request_metadata_recalculation_response.dart'
    as _i15;
import 'package:score_api/src/server/server.dart' as _i1;
import 'package:tonik_util/tonik_util.dart' as _i12;

/// Sheet music and the metadata extracted from it.
class ScoresApi {
  ScoresApi(_i1.Server server)
    : _listScores = _i2.ListScores(server.baseUrl, () => server.client),
      _requestMetadataRecalculation = _i3.RequestMetadataRecalculation(
        server.baseUrl,
        () => server.client,
      ),
      _getMetadataRecalculation = _i4.GetMetadataRecalculation(
        server.baseUrl,
        () => server.client,
      ),
      _getScore = _i5.GetScore(server.baseUrl, () => server.client),
      _putScore = _i6.PutScore(server.baseUrl, () => server.client),
      _deleteScore = _i7.DeleteScore(server.baseUrl, () => server.client),
      _putScoreFavourite = _i8.PutScoreFavourite(
        server.baseUrl,
        () => server.client,
      ),
      _deleteScoreFavourite = _i9.DeleteScoreFavourite(
        server.baseUrl,
        () => server.client,
      ),
      _putScoreMetadata = _i10.PutScoreMetadata(
        server.baseUrl,
        () => server.client,
      );

  final _i2.ListScores _listScores;

  final _i3.RequestMetadataRecalculation _requestMetadataRecalculation;

  final _i4.GetMetadataRecalculation _getMetadataRecalculation;

  final _i5.GetScore _getScore;

  final _i6.PutScore _putScore;

  final _i7.DeleteScore _deleteScore;

  final _i8.PutScoreFavourite _putScoreFavourite;

  final _i9.DeleteScoreFavourite _deleteScoreFavourite;

  final _i10.PutScoreMetadata _putScoreMetadata;

  /// List the scores that changed within a window.
  /// Returns the metadata of every score whose last change falls within the
  /// given window, most recently changed first. Both ends of the window are
  /// inclusive and both are required: a client synchronises by asking for
  /// everything since the moment it last asked.
  ///
  /// A score the caller made a favourite within the window, or no longer one,
  /// is listed too, whenever it last changed itself.
  ///
  /// With `Include-Deleted=true`, a score that was deleted within the window is
  /// listed as well, as nothing but its id and `deleted_at`, in the order of when
  /// it was deleted, so that a client holding a copy knows to drop it. Without it
  /// every item is a whole score. Sets and collections list their deleted ones
  /// always; scores only on request, because the clients built before scores
  /// could be deleted read every item as a score and would fail on the first one
  /// that is not.
  ///
  /// Requires the `score_viewer` role.
  ///
  ///
  /// Security:
  /// - OAuth2: An access token of the OIDC provider the server is configured against, sent as
  /// `Authorization: Bearer {token}`.
  ///
  ///   Required scopes: score_viewer, score_editor
  /// [changesSince] The start of the change window, inclusive.
  /// [changesUntil] The end of the change window, inclusive.
  /// [includeDeleted] Whether the scores deleted within the window are listed too, as nothing but
  /// their id and `deleted_at`. Without it, or with `false`, only the scores there
  /// are are listed, each as a whole score: the listing as it was before scores
  /// could be deleted, which is what clients built before then can read.
  ///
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
  ///
  /// [includeDeleted]:
  /// **Example**:
  /// ```json
  /// true
  /// ```
  _i11.Future<_i12.TonikResult<_i13.ListScoresResponse, _i14.Response>>
  listScores({
    required _i11.DateTime changesSince,
    required _i11.DateTime changesUntil,
    _i11.bool includeDeleted = _i2.ListScores.includeDeletedDefault,
    _i11.String? correlationId,
    _i12.TonikCancellation? cancellation,
  }) async => this._listScores(
    changesSince: changesSince,
    changesUntil: changesUntil,
    includeDeleted: includeDeleted,
    correlationId: correlationId,
    cancellation: cancellation,
  );

  /// Ask for the metadata of every score to be read out of its document again.
  /// Queues a recalculation and answers it as it was queued, with `202
  /// Accepted`: it runs in the background, and is followed with `GET
  /// /scores/metadata/recalculations/{recalculationId}`, which `Location` points
  /// at.
  ///
  /// A recalculation reads the metadata of every score out of its MusicXML
  /// document the way an upload reads it, and corrects the listing of each score
  /// that says something else. The document is what the listing comes from: it
  /// is read out of it on upload, and `PUT /scores/{scoreId}/metadata` writes a
  /// correction into both. A listing can still fall behind its document, when it
  /// was stored by a version of the server that read documents differently or
  /// wrongly — one that put a lyricist among the composers, or did not read a
  /// kind of creator at all. This brings every listing up to what the server
  /// reads today, without anybody having to upload the documents again.
  ///
  /// Only a score whose listing changes counts as changed, and turns up in the
  /// next window a client asks `GET /scores` for. One whose listing already says
  /// what its document says is left alone, so a recalculation with nothing to
  /// correct sends no device after any score. The tags are left as they are:
  /// they are in no document. A document that cannot be read, or that names
  /// something the listing cannot hold, leaves its score as it was and is named
  /// in `unreadable`. Nothing about the documents themselves changes.
  ///
  /// One recalculation runs at a time, and at most one waits behind it. Asked
  /// for while none is running, it starts at once; while one is running, it
  /// waits for that one. Asked for while one is already waiting, nothing is
  /// queued — that one has not started, so it reads everything a second one
  /// would — and the request is refused with `409` and
  /// `recalculation_already_pending`, the waiting one's id in
  /// `recalculationId`.
  ///
  /// The queue is kept by the server across restarts. A recalculation that was
  /// running when the server stopped is run again from the start when it starts
  /// again, unless the server is started with
  /// `-skip-interrupted-recalculation`; then it is left `interrupted`.
  ///
  /// Requires the `score_editor` role, as uploading does: this changes what
  /// everybody reads in the listing.
  ///
  ///
  /// Security:
  /// - OAuth2: An access token of the OIDC provider the server is configured against, sent as
  /// `Authorization: Bearer {token}`.
  ///
  ///   Required scopes: score_viewer, score_editor
  /// [correlationId] An id a caller ties its own requests together with. The server logs the
  /// request under it and answers a failure with it as the `instance` of the
  /// problem, so that reporting a failure is enough to find it. A caller that
  /// sends nothing, or sends something that is not a uuid, is given one.
  ///
  _i11.Future<
    _i12.TonikResult<_i15.RequestMetadataRecalculationResponse, _i14.Response>
  >
  requestMetadataRecalculation({
    _i11.String? correlationId,
    _i12.TonikCancellation? cancellation,
  }) async => this._requestMetadataRecalculation(
    correlationId: correlationId,
    cancellation: cancellation,
  );

  /// Follow a recalculation of the metadata of every score.
  /// Returns the recalculation as it stands: whether it is waiting, running or
  /// over, how many documents it has read of how many, and which scores it
  /// corrected or could not read so far.
  ///
  /// Requires the `score_editor` role, as asking for one does.
  ///
  ///
  /// Security:
  /// - OAuth2: An access token of the OIDC provider the server is configured against, sent as
  /// `Authorization: Bearer {token}`.
  ///
  ///   Required scopes: score_viewer, score_editor
  /// [recalculationId] The id the recalculation was answered with when it was asked for.
  /// [correlationId] An id a caller ties its own requests together with. The server logs the
  /// request under it and answers a failure with it as the `instance` of the
  /// problem, so that reporting a failure is enough to find it. A caller that
  /// sends nothing, or sends something that is not a uuid, is given one.
  ///
  _i11.Future<
    _i12.TonikResult<_i16.GetMetadataRecalculationResponse, _i14.Response>
  >
  getMetadataRecalculation({
    required _i11.String recalculationId,
    _i11.String? correlationId,
    _i12.TonikCancellation? cancellation,
  }) async => this._getMetadataRecalculation(
    recalculationId: recalculationId,
    correlationId: correlationId,
    cancellation: cancellation,
  );

  /// Fetch a single score.
  /// Returns either the metadata of the score or the MusicXML document it was
  /// extracted from, whichever the `Accept` header asks for. Anything that is
  /// not one of the MusicXML media types is answered with the JSON metadata.
  ///
  /// Requires the `score_viewer` role for both representations: the document
  /// is not a way around the role check that protects the metadata.
  ///
  ///
  /// Security:
  /// - OAuth2: An access token of the OIDC provider the server is configured against, sent as
  /// `Authorization: Bearer {token}`.
  ///
  ///   Required scopes: score_viewer, score_editor
  /// [scoreId] The id the score is stored under.
  /// [correlationId] An id a caller ties its own requests together with. The server logs the
  /// request under it and answers a failure with it as the `instance` of the
  /// problem, so that reporting a failure is enough to find it. A caller that
  /// sends nothing, or sends something that is not a uuid, is given one.
  ///
  _i11.Future<_i12.TonikResult<_i17.GetScoreResponse, _i14.Response>> getScore({
    required _i11.String scoreId,
    _i11.String? correlationId,
    _i12.TonikCancellation? cancellation,
  }) async => this._getScore(
    scoreId: scoreId,
    correlationId: correlationId,
    cancellation: cancellation,
  );

  /// Add or replace a score.
  /// Stores the MusicXML document under the given id, replacing whatever was
  /// stored under it before, and extracts the metadata the scores are listed
  /// by. A document that is not MusicXML, or that carries something the
  /// server cannot store such as an unknown instrument, is rejected whole:
  /// nothing of it is left behind.
  ///
  /// Requires the `score_editor` role.
  ///
  ///
  /// Security:
  /// - OAuth2: An access token of the OIDC provider the server is configured against, sent as
  /// `Authorization: Bearer {token}`.
  ///
  ///   Required scopes: score_viewer, score_editor
  /// [scoreId] The id the score is stored under.
  /// [correlationId] An id a caller ties its own requests together with. The server logs the
  /// request under it and answers a failure with it as the `instance` of the
  /// problem, so that reporting a failure is enough to find it. A caller that
  /// sends nothing, or sends something that is not a uuid, is given one.
  ///
  _i11.Future<_i12.TonikResult<_i18.PutScoreResponse, _i14.Response>> putScore({
    required _i19.ScoresScoreIdPutBodyRequestBody body,
    required _i11.String scoreId,
    _i11.String? correlationId,
    _i12.TonikCancellation? cancellation,
  }) async => this._putScore(
    body: body,
    scoreId: scoreId,
    correlationId: correlationId,
    cancellation: cancellation,
  );

  /// Delete a score.
  /// Deletes the score: its document and its metadata are removed. Its id is
  /// kept, with when it was deleted, and it keeps turning up in every change
  /// window of the scores as nothing but its id and `deleted_at`, so that a
  /// client holding a copy learns that it is gone. Fetching it by id answers
  /// 404. Uploading a document under the same id again makes it a score again,
  /// listed as changed rather than deleted.
  ///
  /// A score that is in a set or a collection is not deleted, whoever's set or
  /// collection it is: nothing is taken out of one without its owner doing it.
  /// The answer is 409 with `score_in_use`, and it says where the score is. The
  /// collections are named in `usedInCollections`, and the sets the caller can
  /// read, their own and the ones shared with them, in `usedInSets`; the sets of
  /// other people that the caller cannot read are only counted, in
  /// `usedInOtherSets`, because what somebody else calls a gig the caller is not
  /// in is none of the caller's business.
  ///
  /// Requires the `score_editor` role: the same as uploading or replacing a
  /// score, since it is the same library everybody reads from.
  ///
  ///
  /// Security:
  /// - OAuth2: An access token of the OIDC provider the server is configured against, sent as
  /// `Authorization: Bearer {token}`.
  ///
  ///   Required scopes: score_viewer, score_editor
  /// [scoreId] The id the score is stored under.
  /// [correlationId] An id a caller ties its own requests together with. The server logs the
  /// request under it and answers a failure with it as the `instance` of the
  /// problem, so that reporting a failure is enough to find it. A caller that
  /// sends nothing, or sends something that is not a uuid, is given one.
  ///
  _i11.Future<_i12.TonikResult<_i20.DeleteScoreResponse, _i14.Response>>
  deleteScore({
    required _i11.String scoreId,
    _i11.String? correlationId,
    _i12.TonikCancellation? cancellation,
  }) async => this._deleteScore(
    scoreId: scoreId,
    correlationId: correlationId,
    cancellation: cancellation,
  );

  /// Make a score one of your favourites.
  /// Marks the score as a favourite of the caller's. A favourite is the caller's
  /// alone: it changes nothing for anybody else, and nobody else is told.
  /// Every viewer can read every score, so every viewer can mark any of them.
  ///
  /// The score is listed in the caller's change window from the moment this is
  /// written, on every device they have, and in nobody else's. Its
  /// `last_changed_at` stays what it was: that is about the score and its
  /// document, and neither has changed.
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
  /// [scoreId] The id the score is stored under.
  /// [correlationId] An id a caller ties its own requests together with. The server logs the
  /// request under it and answers a failure with it as the `instance` of the
  /// problem, so that reporting a failure is enough to find it. A caller that
  /// sends nothing, or sends something that is not a uuid, is given one.
  ///
  _i11.Future<_i12.TonikResult<_i21.PutScoreFavouriteResponse, _i14.Response>>
  putScoreFavourite({
    required _i11.String scoreId,
    _i11.String? correlationId,
    _i12.TonikCancellation? cancellation,
  }) async => this._putScoreFavourite(
    scoreId: scoreId,
    correlationId: correlationId,
    cancellation: cancellation,
  );

  /// Make a score no longer one of your favourites.
  /// The score is not a favourite of the caller's any more. The score itself stays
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
  /// [scoreId] The id the score is stored under.
  /// [correlationId] An id a caller ties its own requests together with. The server logs the
  /// request under it and answers a failure with it as the `instance` of the
  /// problem, so that reporting a failure is enough to find it. A caller that
  /// sends nothing, or sends something that is not a uuid, is given one.
  ///
  _i11.Future<
    _i12.TonikResult<_i22.DeleteScoreFavouriteResponse, _i14.Response>
  >
  deleteScoreFavourite({
    required _i11.String scoreId,
    _i11.String? correlationId,
    _i12.TonikCancellation? cancellation,
  }) async => this._deleteScoreFavourite(
    scoreId: scoreId,
    correlationId: correlationId,
    cancellation: cancellation,
  );

  /// Correct what a score says about itself.
  /// Corrects the title, number, creators, languages, copyright and genres of the
  /// score, and the tags it is filed under, and returns the score as it now
  /// reads.
  ///
  /// The body is the metadata as the editor wants it to read, and it is compared
  /// with the score as it is listed — what the editor was shown — to tell what
  /// they changed. Only that is written into the MusicXML document: a field that
  /// is the same as in the listing leaves its element alone, whatever the
  /// document says there, and of the composers, lyricists and languages only the
  /// ones that were added or taken out are. A listing can say less than its document, when
  /// it was read by an older server, and correcting the title of such a score
  /// does not take out of the document the lyricist the editor was never shown.
  ///
  /// What changed is written into the `work`, `movement-number` and
  /// `movement-title`, the `creator`s of the `identification`, its `rights` and
  /// the `miscellaneous-field`s named `genre` in its `miscellaneous`, and the
  /// `lyric-language`s of the `defaults`.
  /// A composer or lyricist that is added gets a `creator` of their own after the
  /// last one of their kind, and one that is taken out takes out only the
  /// `creator` that names them; the others stay as they were written. A language
  /// is added and taken out the same way, as a `lyric-language`, and a genre as a
  /// `miscellaneous-field`. A changed
  /// copyright is written as one `rights` for each of its lines, in place of the
  /// ones there were. Every other byte of the document — the notes, the layout,
  /// the other creators and miscellaneous fields, the comments an editor left in
  /// it — is the byte it was,
  /// and an element the document did not have yet is put where the MusicXML
  /// schema says it goes. A value emptied takes the element out, and a `work`,
  /// `identification`, `miscellaneous` or `defaults` with nothing left in it goes
  /// with it.
  ///
  /// The listing is then read out of the document again, the way an upload reads
  /// it, so the score that comes back is what the document says — including what
  /// it kept that the editor was not shown.
  ///
  /// The tags are not in the document. MusicXML has no element for what a band
  /// files a piece under, and they are the one thing about a score that is
  /// written here rather than read out of what was uploaded; uploading a better
  /// document keeps them.
  ///
  /// The instruments are not written here at all. They are read out of the
  /// music — what the parts are played on — and saying otherwise in a listing
  /// would only make it disagree with the music; a different document is
  /// uploaded with `PUT /scores/{scoreId}`.
  ///
  /// Names are trimmed, and a blank one or one that is already in the list is
  /// dropped rather than refused. A value holding a character an XML document
  /// cannot hold, or an added language that is not a language code, is refused
  /// with `invalid_score_metadata`, and nothing is stored.
  ///
  /// The score counts as changed, so it turns up in the next window a client
  /// asks `GET /scores` for — and a client holding the document should fetch it
  /// again.
  ///
  /// Requires the `score_editor` role, as uploading does: this changes the
  /// document everybody reads.
  ///
  ///
  /// Security:
  /// - OAuth2: An access token of the OIDC provider the server is configured against, sent as
  /// `Authorization: Bearer {token}`.
  ///
  ///   Required scopes: score_viewer, score_editor
  /// [scoreId] The id the score is stored under.
  /// [correlationId] An id a caller ties its own requests together with. The server logs the
  /// request under it and answers a failure with it as the `instance` of the
  /// problem, so that reporting a failure is enough to find it. A caller that
  /// sends nothing, or sends something that is not a uuid, is given one.
  ///
  _i11.Future<_i12.TonikResult<_i23.PutScoreMetadataResponse, _i14.Response>>
  putScoreMetadata({
    required _i24.WriteScoreMetadata body,
    required _i11.String scoreId,
    _i11.String? correlationId,
    _i12.TonikCancellation? cancellation,
  }) async => this._putScoreMetadata(
    body: body,
    scoreId: scoreId,
    correlationId: correlationId,
    cancellation: cancellation,
  );
}
