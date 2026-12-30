import 'package:flutter_test/flutter_test.dart';
import 'package:score/features/playback/instrument_sound.dart';
import 'package:songbird_score/songbird_score.dart';

Part _part(String name, {String? sound, int? program, int? channel}) => Part(
  id: 'P1',
  name: name,
  measures: [],
  instruments: [ScoreInstrument(id: 'I1', name: name, sound: sound)],
  midiInstruments: [
    MidiInstrument(id: 'I1', program: program, channel: channel),
  ],
);

void main() {
  test('what the file says it is goes before everything else', () {
    expect(
      instrumentSoundOf(
        _part('Piano', sound: 'wind.reed.clarinet.bflat', program: 41),
      ),
      InstrumentSound.clarinet,
    );
  });

  test('the more precise sound id is taken', () {
    const sounds = {
      'pluck.guitar.electric': InstrumentSound.electricGuitar,
      'pluck.guitar.nylon-string': InstrumentSound.guitar,
      'wind.reed.saxophone.tenor': InstrumentSound.tenorSaxophone,
      'wind.reed.saxophone': InstrumentSound.altoSaxophone,
      'strings.violin': InstrumentSound.violin,
      'strings.viola': InstrumentSound.viola,
      'voice.soprano': InstrumentSound.voice,
      'drum.timpani': InstrumentSound.timpani,
      'drum.bass-drum': InstrumentSound.drumKit,
    };
    for (final MapEntry(key: id, value: sound) in sounds.entries) {
      expect(instrumentSoundOf(_part('', sound: id)), sound, reason: id);
    }
  });

  test('then the MIDI program', () {
    expect(
      instrumentSoundOf(_part('Melody', program: 74)),
      InstrumentSound.flute,
    );
    expect(
      instrumentSoundOf(_part('Voice', program: 41)),
      InstrumentSound.violin,
    );
  });

  test('a piano program does not overrule a name that says otherwise', () {
    expect(
      instrumentSoundOf(_part('Violin I', program: 1)),
      InstrumentSound.violin,
    );
    expect(
      instrumentSoundOf(_part('Melody', program: 1)),
      InstrumentSound.piano,
    );
  });

  test('the percussion channel is a drum kit', () {
    expect(
      instrumentSoundOf(_part('Set', program: 1, channel: 10)),
      InstrumentSound.drumKit,
    );
  });

  test('then the name, in English and in Dutch', () {
    const names = {
      'Violin II': InstrumentSound.violin,
      'Viool 1': InstrumentSound.violin,
      'Altviool': InstrumentSound.viola,
      'Dwarsfluit': InstrumentSound.flute,
      'Blokfluit': InstrumentSound.recorder,
      'Klarinet in Bes': InstrumentSound.clarinet,
      'Bass Clarinet': InstrumentSound.clarinet,
      'Altsaxofoon': InstrumentSound.altoSaxophone,
      'Tenor Saxophone': InstrumentSound.tenorSaxophone,
      'Engelse hoorn': InstrumentSound.englishHorn,
      'Hoorn in F': InstrumentSound.frenchHorn,
      'Contrabas': InstrumentSound.bass,
      'Basgitaar': InstrumentSound.bassGuitar,
      'Klavecimbel': InstrumentSound.harpsichord,
      'Harp': InstrumentSound.harp,
      'Orgel': InstrumentSound.organ,
      'Zang': InstrumentSound.voice,
      'Sopraan': InstrumentSound.voice,
      'Alt': InstrumentSound.voice,
      'Bas': InstrumentSound.voice,
      'SATB': InstrumentSound.voice,
      'Slagwerk': InstrumentSound.drumKit,
      'Klavier': InstrumentSound.piano,
    };
    for (final MapEntry(key: name, value: sound) in names.entries) {
      expect(instrumentSoundOf(_part(name)), sound, reason: name);
    }
  });

  test('and else a piano', () {
    expect(instrumentSoundOf(_part('Part 1')), InstrumentSound.piano);
    expect(
      instrumentSoundOf(
        Part(id: 'P1', name: '', measures: []),
      ),
      InstrumentSound.piano,
    );
  });

  test('each instrument of a part has its own sound', () {
    final part = Part(
      id: 'P1',
      name: 'Reeds',
      measures: [],
      instruments: [
        ScoreInstrument(id: 'I1', name: 'Flute', sound: 'wind.flutes.flute'),
        ScoreInstrument(id: 'I2', name: 'Oboe', sound: 'wind.reed.oboe'),
      ],
    );

    expect(instrumentSoundOf(part, instrumentId: 'I2'), InstrumentSound.oboe);
    expect(instrumentSoundOf(part), InstrumentSound.flute);
  });
}
