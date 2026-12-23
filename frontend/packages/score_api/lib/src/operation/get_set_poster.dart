// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i3;

import 'package:http/http.dart' as _i5;
import 'package:score_api/src/model/problem_details.dart' as _i8;
import 'package:score_api/src/operation/http_operation.dart' as _i1;
import 'package:score_api/src/response/sets_set_id_poster_get200_response.dart'
    as _i6;
import 'package:score_api/src/response/sets_set_id_poster_get304_response.dart'
    as _i7;
import 'package:score_api/src/response_wrapper/get_set_poster_response.dart'
    as _i2;
import 'package:tonik_util/tonik_util.dart' as _i4;

final class GetSetPoster extends _i1.HttpOperation<_i2.GetSetPosterResponse> {
  GetSetPoster(super.baseUrl, super.clientAccessor);

  _i3.Future<_i4.TonikResult<_i2.GetSetPosterResponse, _i5.Response>> call({
    required _i3.String setId,
    _i3.String? correlationId,
    _i3.String? ifNoneMatch,
    _i4.TonikCancellation? cancellation,
  }) {
    return this.execute(
      cancellation: cancellation,
      prepare: () => _i1.HttpOperationRequest(
        method: 'GET',
        path: _path(setId: setId),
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

  _i3.List<_i3.String> _path({required _i3.String setId}) {
    return [
      r'sets',
      setId.toSimple(explode: false, allowEmpty: false),
      r'poster',
    ];
  }

  _i3.Object? _data() {
    return null;
  }

  _i3.Map<_i3.String, _i3.String> _options({
    _i3.String? correlationId,
    _i3.String? ifNoneMatch,
  }) {
    final _$headers = <_i3.String, _i3.String>{};
    _$headers['Accept'] =
        r'image/jpeg,image/png,image/webp,application/problem+json';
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

  _i2.GetSetPosterResponse _parseResponse(_i5.Response response) {
    final _$mediaType = _i4.extractMediaType(response.headers['content-type']);
    switch ((response.statusCode, _$mediaType)) {
      case (200, r'image/jpeg'):
        final _$body = _i4.TonikFileBytes(
          _i4.decodeResponseBytes(response.bodyBytes),
        );
        return _i2.GetSetPosterResponse200(
          body: _i6.SetsSetIdPosterGet200ResponseJpeg(
            body: _$body,
            eTag: (response.headers[r'etag']).decodeSimpleString(
              context: r'ETag',
            ),
          ),
        );
      case (200, r'image/png'):
        final _$body = _i4.TonikFileBytes(
          _i4.decodeResponseBytes(response.bodyBytes),
        );
        return _i2.GetSetPosterResponse200(
          body: _i6.SetsSetIdPosterGet200ResponsePng(
            body: _$body,
            eTag: (response.headers[r'etag']).decodeSimpleString(
              context: r'ETag',
            ),
          ),
        );
      case (200, r'image/webp'):
        final _$body = _i4.TonikFileBytes(
          _i4.decodeResponseBytes(response.bodyBytes),
        );
        return _i2.GetSetPosterResponse200(
          body: _i6.SetsSetIdPosterGet200ResponseWebp(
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
        return _i2.GetSetPosterResponse304(
          body: _i7.SetsSetIdPosterGet304Response(
            eTag: (response.headers[r'etag']).decodeSimpleString(
              context: r'ETag',
            ),
          ),
        );
      case (400, r'application/problem+json'):
        final _$json = _i4.decodeResponseJson<_i3.Object?>(response.bodyBytes);
        final _$body = _i8.ProblemDetails.fromJson(_$json);
        return _i2.GetSetPosterResponse400(body: _$body);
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
        return _i2.GetSetPosterResponse401(body: _$body);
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
        return _i2.GetSetPosterResponse403(body: _$body);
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
        return _i2.GetSetPosterResponse404(body: _$body);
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
        return _i2.GetSetPosterResponseDefault(body: _$body);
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
