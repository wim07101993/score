import 'dart:async';
import 'dart:convert';

import 'package:behaviour/behaviour.dart';
import 'package:score/features/files/file_saver.dart';
import 'package:score/features/scores/models/score.dart';
import 'package:songbird_music_notation/songbird_music_notation.dart';
import 'package:songbird_musicxml/songbird_musicxml.dart';
import 'package:songbird_score/songbird_score.dart' as bird;

class const DownloadScoreParams({
  required final Score metadata,
  required final bird.Score score,
  required final ScoreController controller,
}) {}

class DownloadScore({
  required super.monitor,
}) extends Behaviour<DownloadScoreParams, void> {
  @override
  String get description => 'downloading score';

  @override
  Future<void> action(
    DownloadScoreParams input,
    BehaviourTrack? track,
  ) async {
    final title = input.metadata.title.trim();
    final name = title.isEmpty
        ? input.metadata.id
        : title.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f]'), '_');

    // TODO get the actually rendered score
    final musicxml = const MusicXmlWriter().write(
      input.score.withParts(input.controller.visibleParts),
    );

    await saveFile(
      bytes: utf8.encode(musicxml),
      mimeType: Score.mediaType,
      filename: '$name.musicxml',
    );
  }
}
