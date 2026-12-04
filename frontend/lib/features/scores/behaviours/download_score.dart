import 'dart:async';
import 'dart:convert';

import 'package:behaviour/behaviour.dart';
import 'package:score/features/files/file_saver.dart';
import 'package:score/features/scores/models/score.dart';

class const DownloadScoreParams({
  required final Score metadata,
  required final String musicxml,
  final String nameSuffix = '',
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

    await saveFile(
      bytes: utf8.encode(input.musicxml),
      mimeType: Score.mediaType,
      filename: '$name${input.nameSuffix}.musicxml',
    );
  }
}
