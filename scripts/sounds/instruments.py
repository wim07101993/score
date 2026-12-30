"""Which recordings every instrument is made from.

The names are the ones of InstrumentSound in
frontend/lib/features/playback/instrument_sound.dart.
"""

from dataclasses import dataclass


@dataclass(frozen=True)
class Source:
    title: str
    makers: tuple[str, ...]
    url: str
    licence: str
    licence_file: str
    changes: str


SOURCES = {
    "vsco": Source(
        title="VSCO 2: Community Edition",
        makers=("Versilian Studios", "Sam Gossner", "Simon Dalzell", "Elan Hickler"),
        url="https://github.com/sgossner/VSCO-2-CE",
        licence="CC0-1.0",
        licence_file="cc0.txt",
        changes="A selection of the recordings: cut, tuned, levelled, filtered, looped and compressed.",
    ),
    "vcsl": Source(
        title="Versilian Community Sample Library",
        makers=("Versilian Studios", "Sam Gossner"),
        url="https://github.com/sgossner/VCSL",
        licence="CC0-1.0",
        licence_file="cc0.txt",
        changes="A selection of the recordings: cut, tuned, levelled, filtered, looped and compressed.",
    ),
    "musescore": Source(
        title="MuseScore General",
        makers=(
            "Frank Wen",
            "Michael Cowgill",
            "S. Christian Collins",
            "Ethan Winer",
            "Michael Schorsch",
        ),
        url="https://github.com/musescore/MuseScore/tree/v4.7.0/share/sound",
        licence="MIT",
        licence_file="musescore-general.txt",
        changes="One instrument taken out of the set, with its loops written out and its recordings compressed again.",
    ),
}


@dataclass(frozen=True)
class Recordings:
    """A folder with one recording per note, and per loudness where there are."""

    source: str
    folder: str
    # sustained: held for as long as the note is, by looping it.
    # short: played as it is, a staccato or a pizzicato.
    # ringing: played as it is and left to die away, like a piano.
    shape: str
    # How many octaves above the name of the file it sounds.
    octave: int = 0
    layers: int = 2
    # Only the recordings that sound in this range of MIDI keys.
    lowest: int = 0
    highest: int = 127
    # How many decibels of the sharpness of a close microphone to take off.
    soften: float = 0
    # Seconds the note goes on sounding once it is let go.
    release: float = 0.25
    # The key that is heard in recordings that do not have it in their name, by
    # the start of their name.
    keys: tuple[tuple[str, float], ...] = ()
    # Takes that are not good enough, by a part of their name: they slide up to
    # their note, or have a click.
    without: tuple[str, ...] = ()
    # The partial that ringing recordings are tuned by, or none to leave them.
    tuned_by: int | None = 1


@dataclass(frozen=True)
class Preset:
    """An instrument of the MuseScore set, as it is made there."""

    program: int
    bank: int = 0


@dataclass(frozen=True)
class Instrument:
    sustained: tuple[Recordings, ...] | Preset
    staccato: tuple[Recordings, ...] = ()
    pizzicato: tuple[Recordings, ...] = ()
    # What brings it to the loudness of the others, in decibels.
    gain: float = 0


def _vsco(folder: str, shape: str, **options) -> tuple[Recordings, ...]:
    return (Recordings("vsco", folder, shape, **options),)


def _vcsl(folder: str, shape: str, **options) -> tuple[Recordings, ...]:
    return (Recordings("vcsl", folder, shape, **options),)


_RECORDERS = "Aerophones/Edge-blown Aerophones/Baroque "
_REEDS = "Aerophones/Reed Aerophones/"
_STRUCK = "Idiophones/Struck Idiophones/"

INSTRUMENTS = {
    "accordion": Instrument(Preset(21), gain=3),
    "altoSaxophone": Instrument(Preset(65), gain=-1),
    "baritoneSaxophone": Instrument(Preset(67), gain=2.5),
    "bass": Instrument(
        _vsco("Strings/Solo Contrabass/SusVib", "sustained", octave=1, without=("_D1_v3",)),
        _vsco("Strings/Solo Contrabass/Spic", "short", octave=1),
        _vsco("Strings/Solo Contrabass/Pizz", "short", octave=1),
        gain=5,
    ),
    "bassGuitar": Instrument(Preset(33), gain=1),
    "bassoon": Instrument(
        _vsco("Woodwinds/Bassoon/vib", "sustained", octave=1),
        _vsco("Woodwinds/Bassoon/stac", "short", octave=1),
        gain=1.5,
    ),
    "celesta": Instrument(Preset(8), gain=2.5),
    "cello": Instrument(
        _vsco("Strings/Cello Section/susvib", "sustained", octave=1, without=("_F4_v3",)),
        _vsco("Strings/Cello Section/spic", "short", octave=1),
        _vsco("Strings/Cello Section/pizzT", "short", octave=1),
        gain=2.5,
    ),
    "clarinet": Instrument(
        _vsco("Woodwinds/Clarinet/susLong", "sustained", octave=1),
        _vsco("Woodwinds/Clarinet/stac", "short", octave=1),
        gain=0.5,
    ),
    "drumKit": Instrument(Preset(0, bank=128)),
    "electricGuitar": Instrument(Preset(27), gain=-5),
    "englishHorn": Instrument(Preset(69), gain=3.5),
    "flute": Instrument(
        _vsco("Woodwinds/Flute/susvib", "sustained", octave=1),
        _vsco("Woodwinds/Flute/stac", "short", octave=1, layers=3),
        gain=-1.5,
    ),
    "frenchHorn": Instrument(
        _vsco(
            "Brass/F Horn/sus",
            "sustained",
            octave=1,
            without=("_G1_", "_A#1_v3", "_F2_v3"),
        ),
        _vsco("Brass/F Horn/stac", "short", octave=1),
        gain=1,
    ),
    "glockenspiel": Instrument(
        _vcsl(_STRUCK + "Glockenspiel", "ringing", octave=1, release=1.5),
        gain=-1,
    ),
    "guitar": Instrument(Preset(24), gain=3),
    "harp": Instrument(
        _vcsl(
            "Chordophones/Composite Chordophones/Concert Harp",
            "ringing",
            release=1.5,
        ),
    ),
    "harpsichord": Instrument(
        _vcsl(
            "Chordophones/Zithers/Harpsichord, French/Sustains",
            "ringing",
            octave=1,
            release=0.2,
        ),
    ),
    "marimba": Instrument(_vcsl(_STRUCK + "Marimba", "ringing", octave=1, release=1), gain=-1),
    "oboe": Instrument(
        _vsco("Woodwinds/Oboe/Vib", "sustained", octave=1),
        _vsco("Woodwinds/Oboe/Stacc", "short", octave=1),
        gain=-1.5,
    ),
    "organ": Instrument(
        _vcsl(
            "Aerophones/Edge-blown Aerophones/Pipe Organ/Quiet",
            "sustained",
            octave=1,
            release=0.35,
        ),
        gain=1,
    ),
    "piano": Instrument(
        _vcsl(
            "Chordophones/Zithers/Grand Piano, Steinway B/NoSus",
            "ringing",
            layers=3,
            release=0.35,
            # A piano is tuned wider than equal temperament on purpose.
            tuned_by=None,
        ),
    ),
    "piccolo": Instrument(
        _vsco("Woodwinds/Piccolo/Sus", "sustained", octave=1),
        _vsco("Woodwinds/Piccolo/Stac", "short", octave=1),
        gain=-1,
    ),
    "recorder": Instrument(
        _vcsl(_RECORDERS + "Alto Recorder/SusVib", "sustained", octave=1)
        + _vcsl(_RECORDERS + "Soprano Recorder/Sustain", "sustained", octave=1, lowest=85),
        _vcsl(_RECORDERS + "Alto Recorder/Staccato", "short", octave=1)
        + _vcsl(_RECORDERS + "Soprano Recorder/Staccato", "short", octave=1, lowest=85),
        gain=1,
    ),
    "sopranoSaxophone": Instrument(
        _vcsl(_REEDS + "Saxello/Vibrato", "sustained", octave=1),
        _vcsl(_REEDS + "Saxello/Staccato", "short", octave=1),
        gain=-1.5,
    ),
    "stringEnsemble": Instrument(
        _vsco("Strings/Cello Section/susvib", "sustained", octave=1, without=("_F4_v3",), highest=54)
        + _vsco("Strings/Violin Section/susVib", "sustained", octave=1),
        _vsco("Strings/Cello Section/spic", "short", octave=1, highest=54)
        + _vsco("Strings/Violin Section/Spic", "short", octave=1),
        _vsco("Strings/Cello Section/pizzT", "short", octave=1, highest=54)
        + _vsco("Strings/Violin Section/Pizz", "short", octave=1),
        gain=2.5,
    ),
    "tenorSaxophone": Instrument(
        _vcsl(_REEDS + "Tenor Saxophone/Vibrato", "sustained", octave=1, without=("_D5_",)),
        _vcsl(_REEDS + "Tenor Saxophone/Staccato", "short", octave=1),
        gain=2,
    ),
    "timpani": Instrument(
        _vcsl(
            "Membranophones/Struck Membranophones/Timpani 1/Hit",
            "ringing",
            release=2,
            keys=(
                # Halfway what its first partial says and what the fifth above
                # that says: the partials of a drum are not a neat series.
                ("Timpani1", 41.95),
                ("Timpani2", 46.65),
                ("Timpani3", 49.4),
                ("Timpani4", 52.25),
                ("Timpani5", 54.4),
            ),
            tuned_by=None,
        ),
        gain=0.5,
    ),
    "trombone": Instrument(
        _vsco("Brass/Tenor Trombone/sus", "sustained", octave=1),
        _vsco("Brass/Tenor Trombone/stac", "short", octave=1),
    ),
    "trumpet": Instrument(
        _vsco("Brass/Trumpet/susvib", "sustained", octave=1),
        _vsco("Brass/Trumpet/stac", "short", octave=1),
        gain=-2,
    ),
    "tuba": Instrument(
        _vsco("Brass/Tuba/sus", "sustained", octave=1, without=("_D#1_v3", "_F1_v3")),
        _vsco("Brass/Tuba/stac", "short", octave=1),
        gain=4,
    ),
    "tubularBells": Instrument(
        # The note of a bell is heard an octave under its second partial, where
        # it has none.
        _vcsl(_STRUCK + "Tubular Bells 1", "ringing", octave=1, release=2, tuned_by=2),
        gain=-4,
    ),
    "vibraphone": Instrument(
        _vcsl(_STRUCK + "Vibraphone/Soft Mallets", "ringing", octave=1, release=0.6),
        gain=-1.5,
    ),
    "viola": Instrument(
        _vsco("Strings/Viola Section/susvib", "sustained", octave=1),
        _vsco("Strings/Viola Section/spic", "short", octave=1),
        _vsco("Strings/Viola Section/pizz", "short", octave=1, without=("_B2_v1_rr1",)),
    ),
    "violin": Instrument(
        _vsco("Strings/Solo Violin/Arco Vib", "sustained", soften=5, without=("_C7_f",)),
        _vsco("Strings/Solo Violin/spic", "short", octave=1, soften=5),
        _vsco("Strings/Solo Violin/Pizz", "short"),
    ),
    "voice": Instrument(Preset(52), gain=3.5),
    "xylophone": Instrument(
        _vcsl(_STRUCK + "Xylophone/Medium Mallets", "ringing", octave=1, release=0.8),
        gain=-2,
    ),
}
