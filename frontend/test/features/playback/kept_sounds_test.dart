@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:score/features/playback/sound_licences.dart';
import 'package:score/features/playback/storage/kept_sounds_io.dart';

import 'test_sounds.dart';

void main() {
  late Directory directory;
  late FileKeptSounds kept;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('sounds');
    addTearDown(() => directory.delete(recursive: true));
    kept = FileKeptSounds(directory: directory);
  });

  test('an instrument that is kept is read back', () async {
    final file = soundFile();
    await kept.write(soundOf('violin', file), file);

    final sound = (await kept.list()).single;
    expect(sound.name, 'violin');
    expect(sound.digest, 'one');
    expect(sound.size, file.length);
    expect(await kept.read(sound), file);
    expect(await kept.readPart(sound, 0, 4), 'SNDS'.codeUnits);
  });

  test('new recordings of an instrument replace the ones before', () async {
    final before = soundFile(recordings: 'before');
    final after = soundFile(recordings: 'after');
    final flute = soundFile();
    await kept.write(soundOf('violin', before), before);
    await kept.write(soundOf('flute', flute), flute);
    await kept.write(soundOf('violin', after, digest: 'two'), after);

    final sounds = {
      for (final sound in await kept.list()) sound.name: sound.digest,
    };
    expect(sounds, {'violin': 'two', 'flute': 'one'});
  });

  test('a file that was being written is not an instrument', () async {
    File('${directory.path}/violin-one.sound.writing').writeAsStringSync('SN');

    expect(await kept.list(), isEmpty);
  });

  test('several can be written and replaced at once', () async {
    for (final digest in ['one', 'two']) {
      await Future.wait([
        for (var i = 0; i < 40; i++)
          kept.write(
            soundOf('sound$i', soundFile(), digest: digest),
            soundFile(),
          ),
      ]);
    }

    final sounds = await kept.list();
    expect(sounds, hasLength(40));
    expect(sounds.map((sound) => sound.digest).toSet(), {'two'});
  });

  test('one that is removed is gone, and may be gone already', () async {
    final file = soundFile();
    await kept.write(soundOf('violin', file), file);
    final sound = (await kept.list()).single;

    await kept.remove(sound);
    await kept.remove(sound);

    expect(await kept.list(), isEmpty);
  });

  test('a full disk is told apart from what else goes wrong', () {
    FileSystemException failure(int code) =>
        FileSystemException('', '', OSError('', code));

    expect(isDiskFull(failure(Platform.isWindows ? 112 : 28)), isTrue);
    expect(isDiskFull(failure(13)), isFalse);
  });

  test('every maker is credited once, with what is made from it', () async {
    for (final name in ['violin', 'flute']) {
      final file = soundFile();
      await kept.write(soundOf(name, file), file);
    }

    final licence = await licencesOf(kept).single;
    expect(licence.packages, ['Test recordings']);
    final text = licence.paragraphs.map((p) => p.text).join('\n');
    expect(text, contains('Somebody, Somebody else'));
    expect(text, contains('https://example.com'));
    expect(text, contains('flute, violin'));
    expect(text, contains('Free to use.'));
  });

  test('without instruments there is nobody to credit', () async {
    expect(await licencesOf(kept).toList(), isEmpty);
  });
}
