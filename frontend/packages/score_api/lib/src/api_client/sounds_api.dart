// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i4;

import 'package:http/http.dart' as _i7;
import 'package:score_api/src/operation/get_sound.dart' as _i3;
import 'package:score_api/src/operation/list_sounds.dart' as _i2;
import 'package:score_api/src/response_wrapper/get_sound_response.dart' as _i8;
import 'package:score_api/src/response_wrapper/list_sounds_response.dart'
    as _i6;
import 'package:score_api/src/server/server.dart' as _i1;
import 'package:tonik_util/tonik_util.dart' as _i5;

/// The recorded instruments a score is played back with.
class SoundsApi {
  SoundsApi(_i1.Server server)
    : _listSounds = _i2.ListSounds(server.baseUrl, () => server.client),
      _getSound = _i3.GetSound(server.baseUrl, () => server.client);

  final _i2.ListSounds _listSounds;

  final _i3.GetSound _getSound;

  /// List the instruments there are sounds of.
  /// Returns every instrument the server has sounds of, by name, without the
  /// sounds themselves. A client compares the digests with those of the copies
  /// it has, and fetches only what is new or changed. The list is empty on a
  /// server that was given no sounds.
  ///
  /// Requires the `score_viewer` role.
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
  _i4.Future<_i5.TonikResult<_i6.ListSoundsResponse, _i7.Response>> listSounds({
    _i4.String? correlationId,
    _i5.TonikCancellation? cancellation,
  }) async => this._listSounds(
    correlationId: correlationId,
    cancellation: cancellation,
  );

  /// Fetch the sounds of one instrument.
  /// Returns the file, with an `ETag` that is its digest: the same tag is the
  /// same file. A caller that sends the tag of the copy it has in
  /// `If-None-Match` is answered `304 Not Modified`, with no body, while that is
  /// still the one.
  ///
  /// Requires the `score_viewer` role.
  ///
  ///
  /// Security:
  /// - OAuth2: An access token of the OIDC provider the server is configured against, sent as
  /// `Authorization: Bearer {token}`.
  ///
  ///   Required scopes: score_viewer, score_editor
  /// [soundName] The name of the instrument, as the list has it.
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
  _i4.Future<_i5.TonikResult<_i8.GetSoundResponse, _i7.Response>> getSound({
    required _i4.String soundName,
    _i4.String? correlationId,
    _i4.String? ifNoneMatch,
    _i5.TonikCancellation? cancellation,
  }) async => this._getSound(
    soundName: soundName,
    correlationId: correlationId,
    ifNoneMatch: ifNoneMatch,
    cancellation: cancellation,
  );
}
