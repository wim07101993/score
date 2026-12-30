import 'package:songbird_score/songbird_score.dart';

/// The instruments playback has recordings of. The name of each is the name
/// the API has it under.
enum InstrumentSound() {
  accordion,
  altoSaxophone,
  bass,
  bassoon,
  bassGuitar,
  celesta,
  cello,
  clarinet,
  drumKit,
  electricGuitar,
  englishHorn,
  flute,
  frenchHorn,
  glockenspiel,
  guitar,
  harp,
  harpsichord,
  marimba,
  oboe,
  organ,
  piano,
  piccolo,
  recorder,
  sopranoSaxophone,
  stringEnsemble,
  tenorSaxophone,
  baritoneSaxophone,
  timpani,
  trombone,
  trumpet,
  tuba,
  tubularBells,
  vibraphone,
  viola,
  violin,
  voice,
  xylophone;

  /// Whether a note goes on for as long as the player keeps it going, and can
  /// become louder on the way. The others only fade once they are struck.
  bool get isSustained => switch (this) {
    .accordion ||
    .altoSaxophone ||
    .bass ||
    .bassoon ||
    .cello ||
    .clarinet ||
    .englishHorn ||
    .flute ||
    .frenchHorn ||
    .oboe ||
    .organ ||
    .piccolo ||
    .recorder ||
    .sopranoSaxophone ||
    .stringEnsemble ||
    .tenorSaxophone ||
    .baritoneSaxophone ||
    .trombone ||
    .trumpet ||
    .tuba ||
    .viola ||
    .violin ||
    .voice => true,
    .bassGuitar ||
    .celesta ||
    .drumKit ||
    .electricGuitar ||
    .glockenspiel ||
    .guitar ||
    .harp ||
    .harpsichord ||
    .marimba ||
    .piano ||
    .timpani ||
    .tubularBells ||
    .vibraphone ||
    .xylophone => false,
  };
}

/// What a note of [part] sounds like: what the file says it is, or else its
/// MIDI program, or else the name of the part. A piano when none of them tell.
InstrumentSound instrumentSoundOf(Part part, {String? instrumentId}) {
  final instrument =
      part.instruments.where((i) => i.id == instrumentId).firstOrNull ??
      part.instruments.firstOrNull;
  final midi =
      part.midiInstruments.where((i) => i.id == instrumentId).firstOrNull ??
      part.midiInstruments.firstOrNull;

  if (_byMusicXmlSound(instrument?.sound) case final sound?) return sound;

  final named =
      _byName(part.name) ??
      _byName(instrument?.name) ??
      _byName(part.abbreviation);
  // The channel MIDI keeps for percussion.
  if (midi?.channel == 10 || midi?.unpitched != null) {
    return InstrumentSound.drumKit;
  }
  final program = midi?.program;
  // Programs that give every part a program write the first one, a piano,
  // where they do not know the instrument.
  if (program == null || program == 1) return named ?? InstrumentSound.piano;
  return _byProgram(program) ?? named ?? InstrumentSound.piano;
}

/// The starts of the sound ids of MusicXML, the more precise ones first.
const Map<String, InstrumentSound> _musicXmlSounds = {
  'brass.french-horn': .frenchHorn,
  'brass.natural-horn': .frenchHorn,
  'brass.trombone': .trombone,
  'brass.tuba': .tuba,
  'brass.sousaphone': .tuba,
  'brass.euphonium': .tuba,
  'brass': .trumpet,
  'drum.timpani': .timpani,
  'drum': .drumKit,
  'metal.cymbal': .drumKit,
  'metal.hi-hat': .drumKit,
  'keyboard.accordion': .accordion,
  'keyboard.bandoneon': .accordion,
  'keyboard.concertina': .accordion,
  'keyboard.celesta': .celesta,
  'keyboard.clavichord': .harpsichord,
  'keyboard.harpsichord': .harpsichord,
  'keyboard.virginal': .harpsichord,
  'keyboard.harmonium': .organ,
  'keyboard.organ': .organ,
  'keyboard': .piano,
  'pitched-percussion.celesta': .celesta,
  'pitched-percussion.glockenspiel': .glockenspiel,
  'pitched-percussion.marimba': .marimba,
  'pitched-percussion.music-box': .celesta,
  'pitched-percussion.tubular-bells': .tubularBells,
  'pitched-percussion.vibraphone': .vibraphone,
  'pitched-percussion.xylophone': .xylophone,
  'pluck.bass': .bassGuitar,
  'pluck.guitar.electric': .electricGuitar,
  'pluck.harp': .harp,
  'pluck': .guitar,
  'strings.cello': .cello,
  'strings.contrabass': .bass,
  'strings.group': .stringEnsemble,
  'strings.viola': .viola,
  'strings.violin': .violin,
  'strings': .stringEnsemble,
  'voice': .voice,
  'wind.flutes.flute.piccolo': .piccolo,
  'wind.flutes.piccolo': .piccolo,
  'wind.flutes.recorder': .recorder,
  'wind.flutes': .flute,
  'wind.reed.bassoon': .bassoon,
  'wind.reed.contrabassoon': .bassoon,
  'wind.reed.clarinet': .clarinet,
  'wind.reed.english-horn': .englishHorn,
  'wind.reed.oboe': .oboe,
  'wind.reed.saxophone.baritone': .baritoneSaxophone,
  'wind.reed.saxophone.bass': .baritoneSaxophone,
  'wind.reed.saxophone.soprano': .sopranoSaxophone,
  'wind.reed.saxophone.tenor': .tenorSaxophone,
  'wind.reed.saxophone': .altoSaxophone,
};

InstrumentSound? _byMusicXmlSound(String? id) {
  if (id == null) return null;
  final sound = id.trim().toLowerCase();
  for (final MapEntry(key: start, :value) in _musicXmlSounds.entries) {
    if (sound == start || sound.startsWith('$start.')) return value;
  }
  return null;
}

/// By the General MIDI [program], which MusicXML counts from 1.
InstrumentSound? _byProgram(int program) => switch (program) {
  >= 1 && <= 6 => .piano,
  7 || 8 => .harpsichord,
  9 || 11 => .celesta,
  10 => .glockenspiel,
  12 => .vibraphone,
  13 => .marimba,
  14 => .xylophone,
  15 => .tubularBells,
  >= 17 && <= 21 => .organ,
  22 || 24 => .accordion,
  25 || 26 => .guitar,
  >= 27 && <= 32 => .electricGuitar,
  33 => .bass,
  >= 34 && <= 40 => .bassGuitar,
  41 => .violin,
  42 => .viola,
  43 => .cello,
  44 => .bass,
  >= 45 && <= 46 => .stringEnsemble,
  47 => .harp,
  48 => .timpani,
  >= 49 && <= 52 => .stringEnsemble,
  >= 53 && <= 55 => .voice,
  57 || 60 || 62 || 63 || 64 => .trumpet,
  58 => .trombone,
  59 => .tuba,
  61 => .frenchHorn,
  65 => .sopranoSaxophone,
  66 => .altoSaxophone,
  67 => .tenorSaxophone,
  68 => .baritoneSaxophone,
  69 => .oboe,
  70 => .englishHorn,
  71 => .bassoon,
  72 => .clarinet,
  73 => .piccolo,
  74 => .flute,
  75 => .recorder,
  >= 76 && <= 80 => .flute,
  _ => null,
};

/// Words of part names in English and Dutch. The first that matches counts, so
/// a name that holds another one (`bass clarinet`, `altviool`) stands before it.
final List<(RegExp, InstrumentSound)> _names = [
  for (final (words, sound) in const <(String, InstrumentSound)>[
    ('sopraansax|soprano sax', .sopranoSaxophone),
    ('tenorsax|tenor sax', .tenorSaxophone),
    ('baritonsax|baritone? sax', .baritoneSaxophone),
    ('altsax|sax', .altoSaxophone),
    ('clarinet|klarinet|basklarinet', .clarinet),
    ('english horn|cor anglais|engelse hoorn|althobo', .englishHorn),
    ('oboe|hobo', .oboe),
    ('bassoon|contrabassoon|fagot|contrafagot', .bassoon),
    ('piccolo', .piccolo),
    ('recorder|blokfluit', .recorder),
    ('flute|fluit|dwarsfluit|altfluit', .flute),
    ('bass guitar|electric bass|basgitaar', .bassGuitar),
    ('electric guitar|elektrische gitaar', .electricGuitar),
    ('guitar|gitaar|ukulele|banjo|mandolin', .guitar),
    ('viola|altviool', .viola),
    ('violin|viool|fiddle', .violin),
    ('cello|violoncello', .cello),
    ('double bass|contrabass|contrabas|string bass', .bass),
    ('strings|strijkers', .stringEnsemble),
    ('harpsichord|klavecimbel|clavecimbel', .harpsichord),
    ('harp', .harp),
    ('french horn|horn|hoorn', .frenchHorn),
    ('trumpet|trompet|cornet|kornet|bugel|flugelhorn', .trumpet),
    ('trombone|bastrombone', .trombone),
    ('tuba|euphonium|eufonium', .tuba),
    ('organ|orgel|harmonium', .organ),
    ('accordion|accordeon', .accordion),
    ('celesta', .celesta),
    ('glockenspiel|klokkenspel', .glockenspiel),
    ('vibraphone|vibrafoon', .vibraphone),
    ('marimba', .marimba),
    ('xylophone|xylofoon', .xylophone),
    ('tubular bells|buisklokken', .tubularBells),
    ('timpani|pauken', .timpani),
    ('drums?|drumset|drumstel|percussion|slagwerk', .drumKit),
    ('piano|klavier|keyboard', .piano),
    (
      'voice|vocals?|choir|stem|zang|koor|soprano|sopraan|mezzo|alto?|tenor|'
          r'baritone?|bariton|bass?|s\.?a\.?t\.?b\.?',
      .voice,
    ),
  ])
    (RegExp('(^|[^a-z])($words)', caseSensitive: false), sound),
];

InstrumentSound? _byName(String? name) {
  if (name == null) return null;
  for (final (words, sound) in _names) {
    if (words.hasMatch(name)) return sound;
  }
  return null;
}
