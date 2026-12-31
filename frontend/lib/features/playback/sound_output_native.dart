import 'dart:async';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:dart_melty_soundfont/soundfont.dart';
import 'package:flutter_soloud/flutter_soloud.dart';
import 'package:score/features/playback/compressed_sound_font.dart';
import 'package:score/features/playback/instrument_sound.dart';
import 'package:score/features/playback/performance.dart';
import 'package:score/features/playback/performed_line.dart';
import 'package:score/features/playback/sound_output.dart';

/// Makes the sound in an isolate of its own, so that drawing the music does not
/// hold it up.
class PlatformSoundOutput() implements SoundOutput {
  /// How many of these have the speakers: the page of the next song is there
  /// before the one before it is gone.
  static int _openCount = 0;

  static const _pieceFrames = Performance.sampleRate ~/ 10;
  static const _pieceSeconds = _pieceFrames / Performance.sampleRate;

  late final Future<_Musicians> _musicians = _open();
  bool _isOpen = false;
  bool _isClosed = false;

  /// Counts the starts and stops, so that what still runs for an earlier one
  /// knows that it is over.
  int _run = 0;
  AudioSource? _source;
  SoundHandle? _handle;
  bool _isPaused = false;

  @override
  final Set<InstrumentSound> instruments = {};

  Future<_Musicians> _open() async {
    _openCount++;
    _isOpen = true;
    if (!SoLoud.instance.isInitialized) {
      await SoLoud.instance.init(lowLatency: false);
    }
    return await _Musicians.gather();
  }

  @override
  Future<void> bringIn(InstrumentSound sound, Uint8List file) async {
    final musicians = await _musicians;
    await musicians.ask(
      _BringIn(sound, TransferableTypedData.fromList([file])),
    );
    instruments.add(sound);
  }

  @override
  Future<void> start({
    required List<PerformedLine> lines,
    required double musicSeconds,
    required Set<int> silentParts,
    required void Function() onEnd,
  }) async {
    await stop();
    final run = _run;
    final musicians = await _musicians;
    await musicians.ask(
      _Start(
        lines: lines,
        musicSeconds: musicSeconds,
        silentParts: silentParts,
      ),
    );
    if (run != _run) return;
    final source = SoLoud.instance.setBufferStream(
      bufferingType: BufferingType.released,
      bufferingTimeNeeds: .2,
      sampleRate: Performance.sampleRate,
      channels: Channels.stereo,
    );
    _source = source;
    _isPaused = false;
    var secondsMade = 0.0;
    var isMade = false;

    Future<void> makeAhead() async {
      while (run == _run &&
          !isMade &&
          secondsMade - position < SoundOutput.secondsAhead) {
        final piece =
            (await musicians.ask(const _Play(_pieceFrames)))! as _Piece;
        if (run != _run) return;
        SoLoud.instance.addAudioDataStream(
          source,
          piece.sound.materialize().asUint8List(),
        );
        secondsMade += _pieceSeconds;
        if (piece.isLast) {
          isMade = true;
          SoLoud.instance.setDataIsEnded(source);
        }
      }
    }

    await makeAhead();
    if (run != _run) return;
    _handle = SoLoud.instance.play(source, paused: _isPaused);
    unawaited(() async {
      try {
        while (run == _run && !(isMade && position > secondsMade - .2)) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          await makeAhead();
        }
      } catch (_) {
        // Whoever stopped it does not wait for the sound that was being made.
        if (run == _run) rethrow;
      } finally {
        if (run == _run) {
          await stop();
          onEnd();
        }
      }
    }());
  }

  @override
  void pause() => _setPaused(true);

  @override
  void resume() => _setPaused(false);

  void _setPaused(bool isPaused) {
    _isPaused = isPaused;
    if (_handle case final handle?) {
      SoLoud.instance.setPause(handle, isPaused);
    }
  }

  @override
  Future<void> stop() async {
    _run++;
    final source = _source;
    _source = null;
    _handle = null;
    if (source != null) await SoLoud.instance.disposeSource(source);
  }

  @override
  void silence(Set<int> parts) => unawaited(_tell(_Silence(parts)));

  @override
  void transpose(int semitones) => unawaited(_tell(_Transpose(semitones)));

  Future<void> _tell(_Request request) async {
    try {
      await (await _musicians).ask(request);
    } catch (_) {
      if (!_isClosed) rethrow;
    }
  }

  @override
  double get position {
    final source = _source;
    if (source == null || _handle == null) return 0;
    final consumed = SoLoud.instance.getStreamTimeConsumed(source);
    return max(0, consumed.inMicroseconds / Duration.microsecondsPerSecond);
  }

  @override
  Future<void> close() async {
    if (!_isOpen || _isClosed) return;
    _isClosed = true;
    await stop();
    try {
      (await _musicians).leave();
    } catch (_) {
      // They never came.
    } finally {
      // An open output keeps the device busy, also when it is silent.
      if (--_openCount == 0) await SoLoud.instance.deinitAsync();
    }
  }
}

sealed class const _Request();

class const _BringIn(
  final InstrumentSound sound,
  final TransferableTypedData file,
) extends _Request;

class const _Start({
  required final List<PerformedLine> lines,
  required final double musicSeconds,
  required final Set<int> silentParts,
}) extends _Request;

class const _Play(final int frames) extends _Request;

class const _Silence(final Set<int> parts) extends _Request;

class const _Transpose(final int semitones) extends _Request;

class const _Piece(
  final TransferableTypedData sound, {
  required final bool isLast,
});

class const _Failure(final Object error);

/// The isolate that makes the sound, as it is seen from outside.
class _Musicians(final Isolate _isolate, final SendPort _requests) {
  static Future<_Musicians> gather() async {
    final ready = ReceivePort();
    final isolate = await Isolate.spawn(
      _play,
      ready.sendPort,
      debugName: 'playback',
    );
    return _Musicians(isolate, await ready.first as SendPort);
  }

  final _replies = <ReceivePort>{};

  Future<Object?> ask(_Request request) async {
    final reply = ReceivePort();
    _replies.add(reply);
    _requests.send((request, reply.sendPort));
    final Object? answer;
    try {
      answer = await reply.first;
    } finally {
      _replies.remove(reply);
    }
    if (answer is _Failure) throw answer.error;
    return answer;
  }

  /// Whoever still waits for an answer gets an error.
  void leave() {
    _isolate.kill();
    for (final reply in _replies.toList()) {
      reply.close();
    }
  }
}

/// What runs in the isolate. An instrument takes a while to get ready, and what
/// is asked in between is answered in between.
Future<void> _play(SendPort ready) async {
  final requests = ReceivePort();
  ready.send(requests.sendPort);
  final instruments = <InstrumentSound, SoundFont>{};
  Performance? performance;

  Future<Object?> answer(_Request request) async {
    switch (request) {
      case _BringIn(:final sound, :final file):
        final instrument = await readCompressedSoundFont(
          file.materialize().asUint8List(),
          (ogg, frames) async {
            final recording = await SoLoud.instance.readSamplesFromMem(
              ogg,
              frames,
            );
            await Future<void>.delayed(Duration.zero);
            return recording;
          },
        );
        instruments[sound] = instrument;
        performance?.bringIn(sound, instrument);
      case _Start(:final lines, :final musicSeconds, :final silentParts):
        final started = Performance(
          lines: lines,
          musicSeconds: musicSeconds,
          silentParts: silentParts,
        );
        performance = started;
        for (final MapEntry(key: sound, value: instrument)
            in instruments.entries) {
          started.bringIn(sound, instrument);
        }
      case _Play(:final frames):
        final sound = performance!.render(frames);
        return _Piece(
          TransferableTypedData.fromList([sound]),
          isLast: performance!.isFinished,
        );
      case _Silence(:final parts):
        performance?.silence(parts);
      case _Transpose(:final semitones):
        performance?.transpose(semitones);
    }
    return null;
  }

  await for (final (_Request request, SendPort reply)
      in requests.cast<(_Request, SendPort)>()) {
    unawaited(() async {
      try {
        reply.send(await answer(request));
      } catch (error) {
        reply.send(_Failure(error.toString()));
      }
    }());
  }
}
