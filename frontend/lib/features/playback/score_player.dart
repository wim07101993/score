import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:fox_logging/fox_logging.dart';
import 'package:score/features/playback/instrument_sound.dart';
import 'package:score/features/playback/performed_line.dart';
import 'package:score/features/playback/screen_lock.dart';
import 'package:score/features/playback/sound_output.dart';
import 'package:score/features/playback/storage/kept_sounds.dart';
import 'package:score/features/playback/timed_score.dart';
import 'package:songbird_music_notation/songbird_music_notation.dart';

enum PlaybackActivity() {
  stopped,

  /// Getting the instruments ready.
  preparing,
  playing,
  paused;

  bool get isUnderway => this != stopped;
}

/// The score cannot be played, as [sounds] are not on this device.
class const InstrumentsMissingException(
  final Set<InstrumentSound> sounds,
) implements Exception {
  @override
  String toString() =>
      'Not on this device: ${sounds.map((sound) => sound.name).join(', ')}';
}

/// Plays the score of [controller] the way it is on the screen: in the key it
/// is shown in, and without the parts that are hidden.
class ScorePlayer({
  required final ScoreController controller,
  required final KeptSounds kept,
  required final Logger logger,
  final SoundOutput Function() openOutput = SoundOutput.open,
  final ScreenLock screenLock = const ScreenLock(),
}) extends ValueNotifier<PlaybackActivity> {
  this : super(PlaybackActivity.stopped) {
    controller.addListener(_followScreen);
    _lifecycle = AppLifecycleListener(onHide: pause);
  }

  late final AppLifecycleListener _lifecycle;
  SoundOutput? _output;

  /// Counts the starts and stops, so that getting ready ends when it is no
  /// longer wanted.
  int _run = 0;
  List<PerformedLine> _lines = const [];

  /// The key the music was in when it started: transposing changes the notes of
  /// the score itself.
  int _startedIn = 0;
  int _transposition = 0;
  Set<int> _silentParts = const {};
  bool _isDisposed = false;

  Set<int> get _hiddenParts => {
    for (final (index, part) in controller.score.parts.indexed)
      if (!controller.isPartVisible(part)) index,
  };

  int get _shownTransposition => controller.transposition.chromaticSemitones;

  /// Plays from the start, or goes on where it was paused.
  ///
  /// Throws an [InstrumentsMissingException] when an instrument of a part that
  /// is shown is not here.
  Future<void> play() async {
    switch (value) {
      case PlaybackActivity.preparing || PlaybackActivity.playing:
        return;
      case PlaybackActivity.paused:
        _output?.resume();
        _become(PlaybackActivity.playing);
        return;
      case PlaybackActivity.stopped:
    }
    final run = ++_run;
    // Before anything else, as a browser only allows it within the tap.
    final output = _output ??= openOutput();
    _become(PlaybackActivity.preparing);
    try {
      final timed = timeScore(controller.score);
      _lines = performedLines(controller.score, timed);
      _startedIn = _shownTransposition;
      _transposition = 0;
      _silentParts = _hiddenParts;
      await _bringIn(output, run);
      if (run != _run) return;
      await output.start(
        lines: _lines,
        musicSeconds: timed.seconds,
        silentParts: _silentParts,
        onEnd: () {
          if (run == _run) _become(PlaybackActivity.stopped);
        },
      );
      if (run != _run) return;
      _become(PlaybackActivity.playing);
      // What changed on the screen while it was getting ready.
      _followScreen();
    } catch (error) {
      if (run != _run) return;
      if (error is! InstrumentsMissingException) {
        // Speakers that did not open do not open later either: the next time
        // starts with new ones.
        _output = null;
        unawaited(_closeBroken(output));
      }
      _become(PlaybackActivity.stopped);
      rethrow;
    }
  }

  /// Pauses the music, or has it not start when it is still getting ready.
  void pause() {
    if (value == PlaybackActivity.preparing) unawaited(stop());
    if (value != PlaybackActivity.playing) return;
    _output?.pause();
    _become(PlaybackActivity.paused);
  }

  Future<void> stop() async {
    _run++;
    _become(PlaybackActivity.stopped);
    await _output?.stop();
  }

  Future<void> _closeBroken(SoundOutput output) async {
    try {
      await output.close();
    } catch (error, stackTrace) {
      logger.info('broken speakers could not be closed', error, stackTrace);
    }
  }

  /// Gets the instruments ready that are heard and that are not ready yet.
  Future<void> _bringIn(SoundOutput output, int run) async {
    final wanted = {
      for (final line in _lines)
        if (!_silentParts.contains(line.part)) line.sound,
    }.difference(output.instruments);
    if (wanted.isEmpty) return;
    final here = {for (final sound in await kept.list()) sound.name: sound};
    final missing = {
      for (final sound in wanted)
        if (!here.containsKey(sound.name)) sound,
    };
    if (missing.isNotEmpty) throw InstrumentsMissingException(missing);
    for (final sound in wanted) {
      final file = await kept.read(here[sound.name]!);
      if (run != _run) return;
      await output.bringIn(sound, file);
      if (run != _run) return;
    }
  }

  void _followScreen() {
    final output = _output;
    if (output == null ||
        (value != PlaybackActivity.playing &&
            value != PlaybackActivity.paused)) {
      return;
    }
    final transposition = _shownTransposition - _startedIn;
    if (transposition != _transposition) {
      _transposition = transposition;
      output.transpose(transposition);
    }
    final hidden = _hiddenParts;
    if (!setEquals(hidden, _silentParts)) {
      _silentParts = hidden;
      output.silence(hidden);
      unawaited(_bringInShown(output));
    }
  }

  Future<void> _bringInShown(SoundOutput output) async {
    final run = _run;
    try {
      await _bringIn(output, run);
    } catch (error, stackTrace) {
      // The rest of the band plays on.
      if (run == _run) {
        logger.warning(
          'A part that is shown again is not heard',
          error,
          stackTrace,
        );
      }
    }
  }

  void _become(PlaybackActivity activity) {
    if (_isDisposed || value == activity) return;
    if (activity == PlaybackActivity.playing) {
      screenLock.hold(isHeld: true);
    } else if (value == PlaybackActivity.playing) {
      screenLock.hold(isHeld: false);
    }
    value = activity;
  }

  @override
  void dispose() {
    _run++;
    _isDisposed = true;
    // Without telling anybody: this can be in the middle of a build.
    if (value == PlaybackActivity.playing) screenLock.hold(isHeld: false);
    controller.removeListener(_followScreen);
    _lifecycle.dispose();
    unawaited(_output?.close());
    super.dispose();
  }
}
