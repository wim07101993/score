import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:score/features/playback/compressed_sound_font.dart';
import 'package:score/features/playback/storage/kept_sounds.dart';

/// Whose recordings the instruments on this device are made from, for the page
/// with the licences of everything the app is made with.
Stream<LicenseEntry> licencesOf(KeptSounds kept) async* {
  final instruments = <String, List<String>>{};
  for (final sound in await kept.list()) {
    final comment = await readSoundFontComment(
      (start, end) => kept.readPart(sound, start, end),
    );
    instruments.putIfAbsent(comment, () => []).add(sound.name);
  }
  for (final MapEntry(key: comment, value: names) in instruments.entries) {
    yield LicenseEntryWithLineBreaks(
      const ['Instruments'],
      'Used for: ${(names..sort()).join(', ')}.\n\n$comment',
    );
  }
}

/// What reads the recordings, everywhere but in a browser.
Stream<LicenseEntry> xiphLicence() async* {
  if (kIsWeb) return;
  yield LicenseEntryWithLineBreaks(
    const ['Xiph.Org'],
    await rootBundle.loadString('assets/licences/xiph.txt'),
  );
}
