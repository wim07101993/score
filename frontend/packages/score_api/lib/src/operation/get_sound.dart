// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i3;

import 'package:http/http.dart' as _i5;
import 'package:score_api/src/model/problem_details.dart' as _i8;
import 'package:score_api/src/operation/http_operation.dart' as _i1;
import 'package:score_api/src/response/sounds_sound_name_get200_response.dart'
    as _i6;
import 'package:score_api/src/response/sounds_sound_name_get304_response.dart'
    as _i7;
import 'package:score_api/src/response_wrapper/get_sound_response.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i4;

final class GetSound extends _i1.HttpOperation<_i2.GetSoundResponse> {
  GetSound(super.baseUrl, super.clientAccessor);

  _i3.Future<_i4.TonikResult<_i2.GetSoundResponse, _i5.Response>> call({
    required _i3.String soundName,
    _i3.String? correlationId,
    _i3.String? ifNoneMatch,
    _i4.TonikCancellation? cancellation,
  }) {
    return this.execute(
      cancellation: cancellation,
      prepare: () => _i1.HttpOperationRequest(
        method: 'GET',
        path: _path(soundName: soundName),
        query: null,
        data: _data(),
        options: _options(
          correlationId: correlationId,
          ifNoneMatch: ifNoneMatch,
        ),
      ),
      decode: _parseResponse,
    );
  }

  _i3.List<_i3.String> _path({required _i3.String soundName}) {
    return [r'sounds', soundName.toSimple(explode: false, allowEmpty: false)];
  }

  _i3.Object? _data() {
    return null;
  }

  _i3.Map<_i3.String, _i3.String> _options({
    _i3.String? correlationId,
    _i3.String? ifNoneMatch,
  }) {
    final _$headers = <_i3.String, _i3.String>{};
    _$headers['Accept'] = r'application/octet-stream,application/problem+json';
    if (correlationId != null) {
      _$headers[r'X-Correlation-ID'] = correlationId.toSimple(
        explode: false,
        allowEmpty: false,
        literal: true,
      );
    }
    if (ifNoneMatch != null) {
      _$headers[r'If-None-Match'] = ifNoneMatch.toSimple(
        explode: false,
        allowEmpty: false,
        literal: true,
      );
    }
    return _$headers;
  }

  _i2.GetSoundResponse _parseResponse(_i5.Response response) {
    final _$mediaType = _i4.extractMediaType(response.headers['content-type']);
    switch ((response.statusCode, _$mediaType)) {
      case (200, r'application/octet-stream'):
        final _$body = _i4.TonikFileBytes(
          _i4.decodeResponseBytes(response.bodyBytes),
        );
        return _i2.GetSoundResponse200(
          body: _i6.SoundsSoundNameGet200Response(
            body: _$body,
            eTag: (response.headers[r'etag']).decodeSimpleString(
              context: r'ETag',
            ),
          ),
        );
      case (200, _):
        final _$content = response.headers['content-type'] ?? 'not specified';
        final _$matched = _$mediaType ?? 'none';
        final _$status = response.statusCode;
        throw _i4.ResponseDecodingException(
          'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
        );
      case (304, _):
        return _i2.GetSoundResponse304(
          body: _i7.SoundsSoundNameGet304Response(
            eTag: (response.headers[r'etag']).decodeSimpleString(
              context: r'ETag',
            ),
          ),
        );
      case (400, r'application/problem+json'):
        final _$json = _i4.decodeResponseJson<_i3.Object?>(response.bodyBytes);
        final _$body = _i8.ProblemDetails.fromJson(_$json);
        return _i2.GetSoundResponse400(body: _$body);
      case (400, _):
        final _$content = response.headers['content-type'] ?? 'not specified';
        final _$matched = _$mediaType ?? 'none';
        final _$status = response.statusCode;
        throw _i4.ResponseDecodingException(
          'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
        );
      case (401, r'application/problem+json'):
        final _$json = _i4.decodeResponseJson<_i3.Object?>(response.bodyBytes);
        final _$body = _i8.ProblemDetails.fromJson(_$json);
        return _i2.GetSoundResponse401(body: _$body);
      case (401, _):
        final _$content = response.headers['content-type'] ?? 'not specified';
        final _$matched = _$mediaType ?? 'none';
        final _$status = response.statusCode;
        throw _i4.ResponseDecodingException(
          'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
        );
      case (403, r'application/problem+json'):
        final _$json = _i4.decodeResponseJson<_i3.Object?>(response.bodyBytes);
        final _$body = _i8.ProblemDetails.fromJson(_$json);
        return _i2.GetSoundResponse403(body: _$body);
      case (403, _):
        final _$content = response.headers['content-type'] ?? 'not specified';
        final _$matched = _$mediaType ?? 'none';
        final _$status = response.statusCode;
        throw _i4.ResponseDecodingException(
          'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
        );
      case (404, r'application/problem+json'):
        final _$json = _i4.decodeResponseJson<_i3.Object?>(response.bodyBytes);
        final _$body = _i8.ProblemDetails.fromJson(_$json);
        return _i2.GetSoundResponse404(body: _$body);
      case (404, _):
        final _$content = response.headers['content-type'] ?? 'not specified';
        final _$matched = _$mediaType ?? 'none';
        final _$status = response.statusCode;
        throw _i4.ResponseDecodingException(
          'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
        );
      case (_, r'application/problem+json'):
        final _$json = _i4.decodeResponseJson<_i3.Object?>(response.bodyBytes);
        final _$body = _i8.ProblemDetails.fromJson(_$json);
        return _i2.GetSoundResponseDefault(body: _$body);
      default:
        final _$content = response.headers['content-type'] ?? 'not specified';
        final _$matched = _$mediaType ?? 'none';
        final _$status = response.statusCode;
        throw _i4.ResponseDecodingException(
          'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
        );
    }
  }
}
