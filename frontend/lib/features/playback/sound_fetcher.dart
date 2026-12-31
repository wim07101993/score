import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:score/features/playback/models/sound.dart';
import 'package:score/features/playback/storage/kept_sounds.dart';
import 'package:score/features/playback/storage/sounds_api.dart';
import 'package:score/storage/api_exception.dart';
import 'package:tonik_util/tonik_util.dart';

/// Brings instruments from the server to this device.
abstract interface class SoundFetcher() {
  /// Whether the system shows how far it is, so that the app need not.
  ValueListenable<bool> get isShownBySystem;

  /// Asks what is needed to go on where the user does not see the app.
  Future<void> askToShow();

  /// Keeps what came in while the app was closed.
  Future<void> keepArrived();

  /// Fetches [sounds] and keeps them, and says so of each.
  ///
  /// Every one of them is tried before this throws what went wrong with one.
  /// Throws a [SoundsCancelledException] when it was told to stop.
  Future<void> fetch(
    List<Sound> sounds, {
    required void Function(Sound sound) onKept,
  });

  Future<void> cancel();
}

class const SoundsCancelledException() implements Exception;

class const SoundIncompleteException(final String name) implements Exception {
  @override
  String toString() => 'The sounds of $name did not come in whole.';
}

/// Fetches for as long as the app is open.
class OpenAppSoundFetcher({
  required final SoundsApi api,
  required final KeptSounds kept,

  /// How long to wait before the first time something is tried again; the time
  /// after that it is twice as long.
  final Duration patience = const Duration(seconds: 2),
}) implements SoundFetcher {
  static const _atOnce = 3;
  static const _tries = 3;

  TonikCancellation? _cancellation;

  @override
  final ValueListenable<bool> isShownBySystem = ValueNotifier(false);

  @override
  Future<void> askToShow() async {}

  @override
  Future<void> keepArrived() async {}

  @override
  Future<void> fetch(
    List<Sound> sounds, {
    required void Function(Sound sound) onKept,
  }) async {
    final cancellation = _cancellation = TonikCancellation();
    final waiting = sounds.toList();
    Object? failure;

    Future<void> work() async {
      while (waiting.isNotEmpty && !cancellation.isCancelled) {
        final sound = waiting.removeAt(0);
        try {
          await _fetchOne(sound, cancellation);
          if (!cancellation.isCancelled) onKept(sound);
        } on NoRoomForSoundsException catch (error) {
          // Nothing else will fit either.
          failure = error;
          waiting.clear();
        } on Exception catch (error) {
          failure ??= error;
        }
      }
    }

    await Future.wait([
      for (var i = 0; i < min(_atOnce, sounds.length); i++) work(),
    ]);
    if (cancellation.isCancelled) {
      throw const SoundsCancelledException();
    }
    if (failure case final failure?) {
      throw failure;
    }
  }

  Future<void> _fetchOne(Sound sound, TonikCancellation cancellation) async {
    for (var attempt = 1; ; attempt++) {
      try {
        final content = await api.get(sound.name, cancellation: cancellation);
        if (cancellation.isCancelled) return;
        if (content.length != sound.size) {
          throw SoundIncompleteException(sound.name);
        }
        return await kept.write(sound, content);
      } on Exception catch (error) {
        final mayPass =
            error is SoundIncompleteException ||
            error is ApiException && (error.statusCode ?? 500) >= 500;
        if (cancellation.isCancelled || !mayPass || attempt == _tries) {
          rethrow;
        }
        await Future.any([
          Future<void>.delayed(patience * attempt),
          cancellation.whenCancelled,
        ]);
      }
    }
  }

  @override
  Future<void> cancel() async => _cancellation?.cancel();
}
