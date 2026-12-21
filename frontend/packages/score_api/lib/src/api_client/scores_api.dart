// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i9;

import 'package:http/http.dart' as _i12;
import 'package:score_api/src/model/write_link.dart' as _i20;
import 'package:score_api/src/model/write_score_metadata.dart' as _i18;
import 'package:score_api/src/operation/create_score_link.dart' as _i7;
import 'package:score_api/src/operation/delete_score.dart' as _i5;
import 'package:score_api/src/operation/get_link.dart' as _i8;
import 'package:score_api/src/operation/get_score.dart' as _i3;
import 'package:score_api/src/operation/list_scores.dart' as _i2;
import 'package:score_api/src/operation/put_score.dart' as _i4;
import 'package:score_api/src/operation/put_score_metadata.dart' as _i6;
import 'package:score_api/src/request_body/scores_score_id_put_body_request_body.dart'
    as _i15;
import 'package:score_api/src/response_wrapper/create_score_link_response.dart'
    as _i19;
import 'package:score_api/src/response_wrapper/delete_score_response.dart'
    as _i16;
import 'package:score_api/src/response_wrapper/get_link_response.dart' as _i21;
import 'package:score_api/src/response_wrapper/get_score_response.dart' as _i13;
import 'package:score_api/src/response_wrapper/list_scores_response.dart'
    as _i11;
import 'package:score_api/src/response_wrapper/put_score_metadata_response.dart'
    as _i17;
import 'package:score_api/src/response_wrapper/put_score_response.dart' as _i14;
import 'package:score_api/src/server/server.dart' as _i1;
import 'package:tonik_util/tonik_util.dart' as _i10;

/// Sheet music and the metadata extracted from it.
class ScoresApi {
  ScoresApi(_i1.Server server)
    : _listScores = _i2.ListScores(server.baseUrl, () => server.client),
      _getScore = _i3.GetScore(server.baseUrl, () => server.client),
      _putScore = _i4.PutScore(server.baseUrl, () => server.client),
      _deleteScore = _i5.DeleteScore(server.baseUrl, () => server.client),
      _putScoreMetadata = _i6.PutScoreMetadata(
        server.baseUrl,
        () => server.client,
      ),
      _createScoreLink = _i7.CreateScoreLink(
        server.baseUrl,
        () => server.client,
      ),
      _getLink = _i8.GetLink(server.baseUrl, () => server.client);

  final _i2.ListScores _listScores;

  final _i3.GetScore _getScore;

  final _i4.PutScore _putScore;

  final _i5.DeleteScore _deleteScore;

  final _i6.PutScoreMetadata _putScoreMetadata;

  final _i7.CreateScoreLink _createScoreLink;

  final _i8.GetLink _getLink;

  /// List the scores that changed within a window.
  /// Returns the metadata of every score whose last change falls within the
  /// given window, most recently changed first. Both ends of the window are
  /// inclusive and both are required: a client synchronises by asking for
  /// everything since the moment it last asked.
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
  _i9.Future<_i10.TonikResult<_i11.ListScoresResponse, _i12.Response>>
  listScores({
    required _i9.DateTime changesSince,
    required _i9.DateTime changesUntil,
    _i9.bool includeDeleted = _i2.ListScores.includeDeletedDefault,
    _i9.String? correlationId,
    _i10.TonikCancellation? cancellation,
  }) async => _listScores(
    changesSince: changesSince,
    changesUntil: changesUntil,
    includeDeleted: includeDeleted,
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
  _i9.Future<_i10.TonikResult<_i13.GetScoreResponse, _i12.Response>> getScore({
    required _i9.String scoreId,
    _i9.String? correlationId,
    _i10.TonikCancellation? cancellation,
  }) async => _getScore(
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
  _i9.Future<_i10.TonikResult<_i14.PutScoreResponse, _i12.Response>> putScore({
    required _i15.ScoresScoreIdPutBodyRequestBody body,
    required _i9.String scoreId,
    _i9.String? correlationId,
    _i10.TonikCancellation? cancellation,
  }) async => _putScore(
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
  /// sets and collections the caller can read, their own and the ones shared
  /// with them, are named in `usedInSets` and `usedInCollections`; the ones of
  /// other people that the caller cannot read are only counted, in
  /// `usedInOtherSets` and `usedInOtherCollections`, because what somebody else
  /// calls a gig the caller is not in is none of the caller's business.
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
  _i9.Future<_i10.TonikResult<_i16.DeleteScoreResponse, _i12.Response>>
  deleteScore({
    required _i9.String scoreId,
    _i9.String? correlationId,
    _i10.TonikCancellation? cancellation,
  }) async => _deleteScore(
    scoreId: scoreId,
    correlationId: correlationId,
    cancellation: cancellation,
  );

  /// Correct what a score says about itself.
  /// Replaces the title, number, creators and copyright of the score, and the
  /// tags it is filed under, and returns the score as it now reads.
  ///
  /// Everything but the tags is written into the MusicXML document as well as
  /// into the metadata the scores are listed by, so that a document downloaded
  /// afterwards says what the listing says: the `work`, `movement-number`,
  /// `movement-title`, the composers and lyricists among the `creator`s of its
  /// `identification`, and its `rights`: one for each line of the copyright, in
  /// place of the ones it had, and only when the copyright changes. Only those elements change. Every other byte of the
  /// document — the notes, the layout, the other creators, the comments an
  /// editor left in it — is the byte it was, and an element the document did not
  /// have yet is put where the MusicXML schema says it goes. A value left empty
  /// takes the element out, and a `work` or `identification` with nothing left in
  /// it goes with it.
  ///
  /// The tags are not in the document. MusicXML has no element for what a band
  /// files a piece under, and they are the one thing about a score that is
  /// written here rather than read out of what was uploaded; uploading a better
  /// document keeps them.
  ///
  /// The languages and the instruments are not written here at all. They are
  /// read out of the music — what the lyrics are in, what the parts are played
  /// on — and saying otherwise in a listing would only make it disagree with the
  /// music; a different document is uploaded with `PUT /scores/{scoreId}`.
  ///
  /// Names are trimmed, and a blank one or one that is already in the list is
  /// dropped rather than refused. A value holding a character an XML document
  /// cannot hold is refused with `invalid_score_metadata`, and nothing is
  /// stored.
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
  _i9.Future<_i10.TonikResult<_i17.PutScoreMetadataResponse, _i12.Response>>
  putScoreMetadata({
    required _i18.WriteScoreMetadata body,
    required _i9.String scoreId,
    _i9.String? correlationId,
    _i10.TonikCancellation? cancellation,
  }) async => _putScoreMetadata(
    body: body,
    scoreId: scoreId,
    correlationId: correlationId,
    cancellation: cancellation,
  );

  /// Make a link to a score.
  /// Makes a link that opens this score for whoever holds it, without an
  /// account and without a role, and answers with it. It is how a score is
  /// handed to somebody who is not a `score_viewer`: the dep who fills in on
  /// Saturday, the singer who wants to practise at home.
  ///
  /// The link stops working by itself, `expires_in_days` days after it is made;
  /// `expires_at` in the answer is that moment by the server's clock.
  ///
  /// Every call makes a link of its own, whichever were made before, and each
  /// runs out on its own. The server names it rather than the client, unlike a
  /// set or an entry: the id of a link is all it takes to read the score, so it
  /// has to be one nobody could have guessed.
  ///
  /// A link opens the score and not a copy of it. Whoever opens it reads the
  /// score as it is at that moment, and a score that is deleted takes its links
  /// along.
  ///
  /// Requires the `score_viewer` role. A link hands out nothing its maker could
  /// not already download and pass on, so making one asks no more of a user
  /// than reading the score does.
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
  _i9.Future<_i10.TonikResult<_i19.CreateScoreLinkResponse, _i12.Response>>
  createScoreLink({
    required _i20.WriteLink body,
    required _i9.String scoreId,
    _i9.String? correlationId,
    _i10.TonikCancellation? cancellation,
  }) async => _createScoreLink(
    body: body,
    scoreId: scoreId,
    correlationId: correlationId,
    cancellation: cancellation,
  );

  /// Fetch the score a link opens.
  /// Returns either the link with the metadata of the score it opens, or the
  /// MusicXML document of that score, whichever the `Accept` header asks for,
  /// the way `/scores/{scoreId}` does. Anything that is not one of the MusicXML
  /// media types is answered with the JSON.
  ///
  /// Public: it asks for no token and no role. The link is the proof — whoever
  /// was given its id was given the score, and that is the only thing the id
  /// opens. This is the one path besides `/healthz` a caller does not have to
  /// say who they are on.
  ///
  /// A link that has run out, one whose score was deleted, and one that never
  /// was are all answered `404` with `link_not_found`. They are not told apart:
  /// a link that is over is not kept, so there is nothing left to tell them
  /// apart by.
  ///
  /// [linkId] The id of the link, which the server gave it when it was made. It is all it
  /// takes to read the score the link opens, so it is only handed to whoever that
  /// score is meant for.
  ///
  /// [correlationId] An id a caller ties its own requests together with. The server logs the
  /// request under it and answers a failure with it as the `instance` of the
  /// problem, so that reporting a failure is enough to find it. A caller that
  /// sends nothing, or sends something that is not a uuid, is given one.
  ///
  _i9.Future<_i10.TonikResult<_i21.GetLinkResponse, _i12.Response>> getLink({
    required _i9.String linkId,
    _i9.String? correlationId,
    _i10.TonikCancellation? cancellation,
  }) async => _getLink(
    linkId: linkId,
    correlationId: correlationId,
    cancellation: cancellation,
  );
}
