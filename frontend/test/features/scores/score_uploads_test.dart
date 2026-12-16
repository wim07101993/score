import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:score/features/scores/behaviours/pick_music_xml_files.dart';
import 'package:score/features/scores/score_uploads.dart';

PickedMusicXmlFile _file(String name, {Future<String> Function()? read}) =>
    PickedMusicXmlFile(name: name, read: read ?? () async => '<$name/>');

Future<void> _settle() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  test('sends no more than a handful of files at once', () async {
    final gates = <String, Completer<void>>{};
    var sending = 0;
    var mostAtOnce = 0;
    final uploads = ScoreUploads(
      upload: (scoreId, musicXml) async {
        sending++;
        mostAtOnce = sending > mostAtOnce ? sending : mostAtOnce;
        await (gates[musicXml] = Completer<void>()).future;
        sending--;
      },
    );
    addTearDown(uploads.dispose);

    final done = uploads.add([for (var i = 0; i < 10; i++) _file('$i')]);
    await _settle();

    expect(
      uploads.uploads.map((upload) => upload.state),
      [
        ...List.filled(ScoreUploads.concurrency, ScoreUploadState.uploading),
        ...List.filled(
          10 - ScoreUploads.concurrency,
          ScoreUploadState.waiting,
        ),
      ],
    );

    while (gates.values.any((gate) => !gate.isCompleted)) {
      for (final gate in gates.values.where((gate) => !gate.isCompleted)) {
        gate.complete();
      }
      await _settle();
    }
    await done;

    expect(mostAtOnce, ScoreUploads.concurrency);
    expect(uploads.uploaded, hasLength(10));
    expect(uploads.isBusy, isFalse);
  });

  test('goes on past a file that failed, and says why it did', () async {
    final uploads = ScoreUploads(
      upload: (scoreId, musicXml) async {
        if (musicXml == '<refused/>') {
          throw Exception('the server said no');
        }
      },
    );
    addTearDown(uploads.dispose);

    await uploads.add([
      _file('first'),
      _file('refused'),
      _file(
        'unreadable',
        read: () async => throw const FormatException('not a score'),
      ),
      _file('last'),
    ]);

    expect(
      uploads.uploaded.map((upload) => upload.file.name),
      ['first', 'last'],
    );
    expect(
      {
        for (final upload in uploads.failed)
          upload.file.name: upload.failure.toString(),
      },
      {
        'refused': 'Exception: the server said no',
        'unreadable': 'FormatException: not a score',
      },
    );
  });

  test('sends a file again as the score it was going to be', () async {
    var refuse = true;
    final sent = <(String, String)>[];
    final uploads = ScoreUploads(
      upload: (scoreId, musicXml) async {
        sent.add((scoreId, musicXml));
        if (refuse && musicXml == '<b/>') {
          throw Exception('nothing answered');
        }
      },
    );
    addTearDown(uploads.dispose);
    await uploads.add([_file('a'), _file('b')]);
    final failed = uploads.failed.single;

    refuse = false;
    await uploads.retry(failed);

    expect(failed.state, ScoreUploadState.uploaded);
    expect(failed.failure, isNull);
    expect(
      sent.where((upload) => upload.$2 == '<b/>').map((upload) => upload.$1),
      [failed.scoreId, failed.scoreId],
    );
    expect(sent.where((upload) => upload.$2 == '<a/>'), hasLength(1));
  });

  test('sends every failed file again at once', () async {
    var refuse = true;
    final uploads = ScoreUploads(
      upload: (scoreId, musicXml) async {
        if (refuse) {
          throw Exception('offline');
        }
      },
    );
    addTearDown(uploads.dispose);
    await uploads.add([_file('a'), _file('b'), _file('c')]);
    expect(uploads.failed, hasLength(3));

    refuse = false;
    await uploads.retryFailed();

    expect(uploads.uploaded, hasLength(3));
    expect(uploads.failed, isEmpty);
  });

  test('sends nothing that is still waiting once it is disposed', () async {
    final gate = Completer<void>();
    final sent = <String>[];
    final uploads = ScoreUploads(
      upload: (scoreId, musicXml) async {
        sent.add(musicXml);
        await gate.future;
      },
    );

    final done = uploads.add([for (var i = 0; i < 5; i++) _file('$i')]);
    await _settle();
    uploads.dispose();
    gate.complete();
    await done;

    expect(sent, hasLength(ScoreUploads.concurrency));
  });
}
