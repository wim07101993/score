import 'dart:async';
import 'dart:js_interop';
import 'dart:math';
import 'dart:typed_data';

import 'package:score/features/playback/instrument_sound.dart';
import 'package:score/features/playback/performance.dart';
import 'package:score/features/playback/performed_line.dart';
import 'package:score/features/playback/playable_instrument.dart';
import 'package:score/features/playback/sound_output.dart';
import 'package:web/web.dart' as web;

/// Makes the sound in between everything else the page does, as a web app has
/// no isolates, and hands it to the browser to play.
class PlatformSoundOutput() implements SoundOutput {
  this {
    unawaited(_context.resume().toDart);
  }

  static const _pieceFrames = Performance.sampleRate ~/ 10;
  static const _pieceSeconds = _pieceFrames / Performance.sampleRate;

  /// At the rate the pieces are made at: the browser converts each piece on its
  /// own, which ticks where they meet.
  final _context = web.AudioContext(
    web.AudioContextOptions(sampleRate: Performance.sampleRate),
  );
  final _instruments = <InstrumentSound, PlayableInstrument>{};

  /// Counts the starts and stops, so that what still runs for an earlier one
  /// knows that it is over.
  int _run = 0;
  Performance? _performance;
  final _pieces = <web.AudioBufferSourceNode>[];

  /// When the music started, on the clock of [_context]. That stands still
  /// while it is paused.
  double _startedAt = 0;

  @override
  Set<InstrumentSound> get instruments => _instruments.keys.toSet();

  @override
  Future<void> bringIn(InstrumentSound sound, Uint8List file) async {
    // Reads at this rate whatever the rate of the speakers is.
    final reader = web.OfflineAudioContext(
      1.toJS,
      1,
      Performance.sampleRate,
    );
    final instrument = await readPlayableInstrument(file, (mp3, _) async {
      // The browser takes the bytes away from whoever hands them over.
      final copy = Uint8List.fromList(mp3).buffer.toJS;
      final recording = await reader.decodeAudioData(copy).toDart;
      return recording.getChannelData(0).toDart;
    });
    _instruments[sound] = instrument;
    _performance?.bringIn(sound, instrument);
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
    final performance = Performance(
      lines: lines,
      musicSeconds: musicSeconds,
      silentParts: silentParts,
    );
    for (final MapEntry(key: sound, value: instrument)
        in _instruments.entries) {
      performance.bringIn(sound, instrument);
    }
    _performance = performance;
    await _context.resume().toDart;
    if (run != _run) return;
    _startedAt = _context.currentTime + SoundOutput.secondsAhead / 2;
    unawaited(_makeSound(run, performance, onEnd));
  }

  Future<void> _makeSound(
    int run,
    Performance performance,
    void Function() onEnd,
  ) async {
    var secondsMade = 0.0;
    while (run == _run && position < performance.seconds) {
      final ahead = _startedAt + secondsMade - _context.currentTime;
      if (performance.isFinished || ahead > SoundOutput.secondsAhead) {
        await Future<void>.delayed(const Duration(milliseconds: 40));
        continue;
      }
      // Too late, for instance as the page was drawing something large: goes on
      // from here rather than skipping what was missed.
      if (ahead < 0) _startedAt = _context.currentTime + .1 - secondsMade;
      _playAt(_startedAt + secondsMade, performance.render(_pieceFrames));
      secondsMade += _pieceSeconds;
      await Future<void>.delayed(Duration.zero);
    }
    if (run != _run) return;
    await stop();
    onEnd();
  }

  void _playAt(double time, Int16List sound) {
    final buffer = _context.createBuffer(
      2,
      _pieceFrames,
      Performance.sampleRate,
    );
    for (var channel = 0; channel < 2; channel++) {
      final samples = Float32List(_pieceFrames);
      for (var i = 0; i < _pieceFrames; i++) {
        samples[i] = sound[i * 2 + channel] / 32768;
      }
      buffer.copyToChannel(samples.toJS, channel);
    }
    final piece = _context.createBufferSource()..buffer = buffer;
    piece.connect(_context.destination);
    piece.start(time);
    _pieces.add(piece);
    // The first ones have long been heard.
    if (_pieces.length > 40) _pieces.removeRange(0, 20);
  }

  @override
  void pause() => unawaited(_context.suspend().toDart);

  @override
  void resume() => unawaited(_context.resume().toDart);

  @override
  Future<void> stop() async {
    _run++;
    _performance = null;
    for (final piece in _pieces) {
      piece.stop();
    }
    _pieces.clear();
  }

  @override
  void silence(Set<int> parts) => _performance?.silence(parts);

  @override
  void transpose(int semitones) => _performance?.transpose(semitones);

  @override
  double get position =>
      _performance == null ? 0 : max(0, _context.currentTime - _startedAt);

  @override
  Future<void> close() async {
    await stop();
    _instruments.clear();
    await _context.close().toDart;
  }
}
