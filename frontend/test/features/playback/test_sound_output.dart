import 'dart:typed_data';

import 'package:score/features/playback/instrument_sound.dart';
import 'package:score/features/playback/performed_line.dart';
import 'package:score/features/playback/sound_output.dart';

/// Speakers that write down what they are asked.
class TestSoundOutput() implements SoundOutput {
  final List<String> asked = [];
  List<PerformedLine> lines = const [];
  void Function()? end;

  /// What getting an instrument ready waits for.
  Future<void>? hold;

  @override
  final Set<InstrumentSound> instruments = {};

  @override
  Future<void> bringIn(InstrumentSound sound, Uint8List file) async {
    await hold;
    asked.add('bring in ${sound.name}');
    instruments.add(sound);
  }

  @override
  Future<void> start({
    required List<PerformedLine> lines,
    required double musicSeconds,
    required Set<int> silentParts,
    required void Function() onEnd,
  }) async {
    asked.add('start without $silentParts');
    this.lines = lines;
    end = onEnd;
  }

  @override
  void pause() => asked.add('pause');

  @override
  void resume() => asked.add('resume');

  @override
  Future<void> stop() async => asked.add('stop');

  @override
  void silence(Set<int> parts) => asked.add('silence $parts');

  @override
  void transpose(int semitones) => asked.add('transpose $semitones');

  @override
  double get position => 0;

  @override
  Future<void> close() async => asked.add('close');
}
