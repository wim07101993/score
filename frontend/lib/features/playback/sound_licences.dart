import 'package:flutter/foundation.dart';
import 'package:score/features/playback/models/sound.dart';
import 'package:score/features/playback/storage/kept_sounds.dart';

/// Whose recordings the instruments on this device are made from, for the page
/// with the licences of everything the app is made with.
Stream<LicenseEntry> licencesOf(KeptSounds kept) async* {
  final instruments = <String, List<String>>{};
  final credits = <String, SoundCredit>{};
  for (final sound in await kept.list()) {
    for (final credit in await kept.creditsOf(sound)) {
      credits[credit.title] = credit;
      instruments.putIfAbsent(credit.title, () => []).add(sound.name);
    }
  }
  for (final MapEntry(key: title, value: credit) in credits.entries) {
    yield LicenseEntryWithLineBreaks(
      [title],
      'Recordings by ${credit.makers.join(', ')}.\n\n'
      '${credit.source}\n\n'
      'Used for the instruments: ${(instruments[title]!..sort()).join(', ')}.'
      '\n\n'
      '${credit.changes}\n\n'
      'Licence: ${credit.licence}\n\n'
      '${credit.licenceText}',
    );
  }
}
