import 'dart:typed_data';

import 'package:score/features/playback/models/sound.dart';
import 'package:score/storage/api_exception.dart';
import 'package:score/storage/clients.dart';
import 'package:score/storage/error_extensions.dart';
import 'package:score_api/score_api.dart' as api;
import 'package:tonik_util/tonik_util.dart';

class const SoundsApi({
  required final ApiClientFactory clientFactory,
}) {
  api.SoundsApi get _api => clientFactory.build(api.SoundsApi.new);

  /// The instruments the server has that this version of the app can play.
  Future<List<Sound>> list() async {
    final result = await _api.listSounds();
    return switch (result) {
      TonikSuccess(:final value) => switch (value) {
        api.ListSoundsResponse200(:final body) => [
          for (final sound in body)
            if (sound.format == Sound.playableFormat)
              Sound(
                name: sound.name,
                digest: sound.digest,
                size: sound.size,
                format: sound.format,
              ),
        ],
        api.ListSoundsResponse400(:final body) => throw body.toApiException(),
        api.ListSoundsResponse401(:final body) => throw body.toApiException(),
        api.ListSoundsResponse403(:final body) => throw body.toApiException(),
        api.ListSoundsResponseDefault(:final body) =>
          throw body.toApiException(),
      },
      TonikError() => throw result.toApiException(),
    };
  }

  Future<Uint8List> get(String name, {TonikCancellation? cancellation}) async {
    final result = await _api.getSound(
      soundName: name,
      cancellation: cancellation,
    );
    return switch (result) {
      TonikSuccess(:final value) => switch (value) {
        api.GetSoundResponse200(:final body) => Uint8List.fromList(
          body.body.toBytes(),
        ),
        api.GetSoundResponse304() => throw ApiException.fromUnexpectedResponse(
          response: result.response,
        ),
        api.GetSoundResponse400(:final body) => throw body.toApiException(),
        api.GetSoundResponse401(:final body) => throw body.toApiException(),
        api.GetSoundResponse403(:final body) => throw body.toApiException(),
        api.GetSoundResponse404(:final body) => throw body.toApiException(),
        api.GetSoundResponseDefault(:final body) => throw body.toApiException(),
      },
      TonikError() => throw result.toApiException(),
    };
  }
}
