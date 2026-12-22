// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i3;

import 'package:http/http.dart' as _i5;
import 'package:score_api/src/model/problem_details.dart' as _i8;
import 'package:score_api/src/operation/http_operation.dart' as _i1;
import 'package:score_api/src/request_body/collections_collection_id_cover_put_body_request_body.dart'
    as _i6;
import 'package:score_api/src/response/collections_collection_id_cover_put204_response.dart'
    as _i7;
import 'package:score_api/src/response_wrapper/put_collection_cover_response.dart'
    as _i2;
import 'package:tonik_util/tonik_util.dart' as _i4;

final class PutCollectionCover
    extends _i1.HttpOperation<_i2.PutCollectionCoverResponse> {
  PutCollectionCover(super.baseUrl, super.clientAccessor);

  _i3.Future<_i4.TonikResult<_i2.PutCollectionCoverResponse, _i5.Response>>
  call({
    required _i6.CollectionsCollectionIdCoverPutBodyRequestBody body,
    required _i3.String collectionId,
    _i3.String? correlationId,
    _i4.TonikCancellation? cancellation,
  }) {
    return this.execute(
      cancellation: cancellation,
      prepare: () => _i1.HttpOperationRequest(
        method: 'PUT',
        path: _path(collectionId: collectionId),
        query: null,
        data: _data(body: body),
        options: _options(correlationId: correlationId, body: body),
      ),
      decode: _parseResponse,
    );
  }

  _i3.List<_i3.String> _path({required _i3.String collectionId}) {
    return [
      r'collections',
      collectionId.toSimple(explode: false, allowEmpty: false),
      r'cover',
    ];
  }

  _i3.Object? _data({
    required _i6.CollectionsCollectionIdCoverPutBodyRequestBody body,
  }) {
    return switch (body) {
      final _i6.CollectionsCollectionIdCoverPutBodyRequestBodyPng value =>
        value.value.toBytes(),
      final _i6.CollectionsCollectionIdCoverPutBodyRequestBodyJpeg value =>
        value.value.toBytes(),
    };
  }

  _i3.Map<_i3.String, _i3.String> _options({
    required _i6.CollectionsCollectionIdCoverPutBodyRequestBody body,
    _i3.String? correlationId,
  }) {
    final _$contentType = switch (body) {
      _i6.CollectionsCollectionIdCoverPutBodyRequestBodyPng _ => r'image/png',

      _i6.CollectionsCollectionIdCoverPutBodyRequestBodyJpeg _ => r'image/jpeg',
    };
    final _$headers = <_i3.String, _i3.String>{};
    _$headers['Accept'] = r'application/problem+json';
    if (correlationId != null) {
      _$headers[r'X-Correlation-ID'] = correlationId.toSimple(
        explode: false,
        allowEmpty: false,
        literal: true,
      );
    }
    _$headers[r'Content-Type'] = _$contentType;
    return _$headers;
  }

  _i2.PutCollectionCoverResponse _parseResponse(_i5.Response response) {
    final _$mediaType = _i4.extractMediaType(response.headers['content-type']);
    switch ((response.statusCode, _$mediaType)) {
      case (204, _):
        return _i2.PutCollectionCoverResponse204(
          body: _i7.CollectionsCollectionIdCoverPut204Response(
            eTag: (response.headers[r'etag']).decodeSimpleString(
              context: r'ETag',
            ),
          ),
        );
      case (400, r'application/problem+json'):
        final _$json = _i4.decodeResponseJson<_i3.Object?>(response.bodyBytes);
        final _$body = _i8.ProblemDetails.fromJson(_$json);
        return _i2.PutCollectionCoverResponse400(body: _$body);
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
        return _i2.PutCollectionCoverResponse401(body: _$body);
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
        return _i2.PutCollectionCoverResponse403(body: _$body);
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
        return _i2.PutCollectionCoverResponse404(body: _$body);
      case (404, _):
        final _$content = response.headers['content-type'] ?? 'not specified';
        final _$matched = _$mediaType ?? 'none';
        final _$status = response.statusCode;
        throw _i4.ResponseDecodingException(
          'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
        );
      case (413, r'application/problem+json'):
        final _$json = _i4.decodeResponseJson<_i3.Object?>(response.bodyBytes);
        final _$body = _i8.ProblemDetails.fromJson(_$json);
        return _i2.PutCollectionCoverResponse413(body: _$body);
      case (413, _):
        final _$content = response.headers['content-type'] ?? 'not specified';
        final _$matched = _$mediaType ?? 'none';
        final _$status = response.statusCode;
        throw _i4.ResponseDecodingException(
          'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
        );
      case (415, r'application/problem+json'):
        final _$json = _i4.decodeResponseJson<_i3.Object?>(response.bodyBytes);
        final _$body = _i8.ProblemDetails.fromJson(_$json);
        return _i2.PutCollectionCoverResponse415(body: _$body);
      case (415, _):
        final _$content = response.headers['content-type'] ?? 'not specified';
        final _$matched = _$mediaType ?? 'none';
        final _$status = response.statusCode;
        throw _i4.ResponseDecodingException(
          'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
        );
      case (_, r'application/problem+json'):
        final _$json = _i4.decodeResponseJson<_i3.Object?>(response.bodyBytes);
        final _$body = _i8.ProblemDetails.fromJson(_$json);
        return _i2.PutCollectionCoverResponseDefault(body: _$body);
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
