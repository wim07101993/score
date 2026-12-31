import 'dart:typed_data';

import 'package:score/features/playback/instrument_sound.dart';
import 'package:score/features/playback/performed_line.dart';
import 'package:score/features/playback/sound_output_native.dart'
    if (dart.library.js_interop) 'package:score/features/playback/sound_output_web.dart';

/// Where the music comes out: the speakers of this device.
///
/// Making the sound takes too much work to do right when it is needed. It is
/// made [secondsAhead], which is also how long a change takes to be heard.
abstract interface class SoundOutput {
  /// Has to be called from within a tap: a browser lets nothing be heard
  /// otherwise.
  factory open() = PlatformSoundOutput;

  static const secondsAhead = .7;

  /// The instruments that are ready to be played on.
  Set<InstrumentSound> get instruments;

  /// Gets [file] ready to be played on. Also while the music plays, when it
  /// joins in.
  Future<void> bringIn(InstrumentSound sound, Uint8List file);

  /// Plays [lines] from the start, instead of what was played before. The
  /// future completes once it is heard.
  Future<void> start({
    required List<PerformedLine> lines,
    required double musicSeconds,
    required Set<int> silentParts,
    required void Function() onEnd,
  });

  void pause();

  void resume();

  Future<void> stop();

  /// Lets nothing be heard of [parts], and everything of the others.
  void silence(Set<int> parts);

  /// Has the music sound [semitones] higher than the notes say.
  void transpose(int semitones);

  /// How many seconds of the music have been heard.
  double get position;

  /// Lets go of the speakers and of every instrument.
  Future<void> close();
}
