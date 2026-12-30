#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.12"
# dependencies = ["numpy==2.5.5", "soundfile==0.14.0"]
# ///
"""Makes the instruments a score is played back with out of free recordings.

    scripts/sounds/build.py             # all of them, and the archive
    scripts/sounds/build.py violin oboe # only these, and no archive

Needs uv, and ffmpeg with libmp3lame. What it downloads is kept in
.sounds/recordings, what it makes is in .sounds/instruments.

A file holds the instrument as a sound font (SF2) of which every recording is
an mp3 of its own:

    "SNDS", the length of the header (uint32, little endian), the header (JSON),
    the sound font up to its recordings, the rest of the sound font, the mp3s.

Every mp3 is one channel at 44.1 kHz. A click stands a fixed number of samples
before the recording starts (`clickToStart`), because decoders differ in how
much silence they put in front. The banks of the sound font are how a note is
played: 0 sustained, 1 legato, 2 staccato, 3 pizzicato.
"""

import gzip
import hashlib
import io
import json
import re
import shutil
import struct
import subprocess
import sys
import tarfile
import urllib.parse
import urllib.request
from concurrent.futures import ProcessPoolExecutor, ThreadPoolExecutor
from dataclasses import dataclass, field
from pathlib import Path

import numpy as np
import soundfile
from instruments import INSTRUMENTS, SOURCES, Preset, Recordings

HERE = Path(__file__).resolve().parent
WORK = HERE.parent.parent / ".sounds"
DOWNLOADS = WORK / "recordings"
OUTPUT = WORK / "instruments"

FORMAT = 1
RATE = 44100
BITRATE = "64k"
CLICK_AT = 200
START_AT = 2646

# The commits the recordings are taken from, so that a build can be repeated.
REPOSITORIES = {
    "vsco": ("sgossner/VSCO-2-CE", "52ceb8232052f43e60090dbdccc6eff7d0252ac2"),
    "vcsl": ("sgossner/VCSL", "7f9e4b50cf48d03092cbcb8091c77bc67cd81409"),
}
SOUND_FONT_URL = "https://raw.githubusercontent.com/musescore/MuseScore/v4.7.0/share/sound/MS%20Basic.sf3"
SOUND_FONT_SHA256 = "5ea2375e8bd7d8e71def1036978c1621e85b66934169b6a2744b27b9b3c2d99c"

BANKS = {"sustained": 0, "legato": 1, "staccato": 2, "pizzicato": 3}

# Generators of a sound font, by the numbers its specification gives them.
START_OFFSET, PAN, ATTACK, RELEASE, REVERB = 0, 17, 34, 38, 16
INSTRUMENT, KEYS, VELOCITIES, SAMPLE, LOOPS = 41, 43, 44, 53, 54


@dataclass
class Sample:
    pcm: np.ndarray
    key: int
    cents: int = 0
    loop: tuple[int, int] | None = None


@dataclass
class SoundFont:
    samples: list[Sample] = field(default_factory=list)
    # The zones of every instrument: raw generators, and the sample they are of.
    instruments: list[list[tuple[bytes, int]]] = field(default_factory=list)
    # By bank: raw generators, and the instrument they are of.
    presets: dict[int, list[tuple[bytes, int]]] = field(default_factory=dict)


# ------------------------------------------------------------------ downloads


def download(url: str, to: Path) -> Path:
    if not to.exists():
        to.parent.mkdir(parents=True, exist_ok=True)
        partial = to.with_name(to.name + ".part")
        with urllib.request.urlopen(url, timeout=60) as answer, partial.open("wb") as file:
            shutil.copyfileobj(answer, file)
        partial.rename(to)
    return to


def paths_in(source: str) -> list[str]:
    repository, commit = REPOSITORIES[source]
    listing = download(
        f"https://api.github.com/repos/{repository}/git/trees/{commit}?recursive=1",
        DOWNLOADS / source / f"{commit}.json",
    )
    return [entry["path"] for entry in json.loads(listing.read_text())["tree"]]


NOTES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
LOUDNESS = {"pp": 0, "p": 1, "soft": 1, "mp": 2, "med": 2, "medium": 2, "mf": 3, "f": 4, "loud": 4, "ff": 5}


def key_of(recordings: Recordings, name: str) -> float:
    for start, key in recordings.keys:
        if name.startswith(start):
            return key
    note = re.search(r"_([A-G])(#?)(\d)(?=[_.])", name)
    if note is None:
        raise ValueError(f"no note in the name of {name}")
    semitone = NOTES[note[1]] + (1 if note[2] else 0)
    return semitone + 12 * (int(note[3]) + 1 + recordings.octave)


def loudness_of(name: str) -> int:
    numbered = re.search(r"_vl?(\d)(?=[_.])", name)
    if numbered:
        return int(numbered[1])
    marked = re.search(r"_(pp|p|mp|mf|f|ff|soft|med|medium|loud)\d?(?=[_.])", name)
    return LOUDNESS[marked[1]] if marked else 0


def choose(recordings: Recordings) -> list[tuple[int, int, int, str]]:
    """The recordings to use: their key, the velocities they are for, and where
    they are. One per key and loudness; the takes to alternate with are left."""
    takes: dict[int, dict[int, str]] = {}
    for path in sorted(paths_in(recordings.source)):
        folder, _, name = path.rpartition("/")
        if folder != recordings.folder or not name.lower().endswith(".wav"):
            continue
        if any(part in name for part in recordings.without):
            continue
        key = round(key_of(recordings, name))
        if recordings.lowest <= key <= recordings.highest:
            takes.setdefault(key, {}).setdefault(loudness_of(name), path)
    if not takes:
        raise ValueError(f"no recordings in {recordings.folder}")

    chosen = []
    for key, by_loudness in sorted(takes.items()):
        layers = sorted(by_loudness)
        count = min(recordings.layers, len(layers))
        layers = [layers[round(i)] for i in np.linspace(0, len(layers) - 1, count)] if count > 1 else [layers[-1]]
        tops = {1: [127], 2: [68, 127], 3: [58, 92, 127]}[count]
        for layer, low, high in zip(layers, [0, *(top + 1 for top in tops)], tops):
            chosen.append((key, low, high, by_loudness[layer]))
    return chosen


def fetch(source: str, path: str) -> Path:
    repository, commit = REPOSITORIES[source]
    return download(
        f"https://raw.githubusercontent.com/{repository}/{commit}/{urllib.parse.quote(path)}",
        DOWNLOADS / source / path,
    )


# ------------------------------------------------------------------ recordings


def decode(content: bytes, channels: int, *form: str) -> np.ndarray:
    answer = subprocess.run(
        ["ffmpeg", "-v", "error", *form, "-i", "-", "-f", "f32le", "-ac", str(channels), "-ar", str(RATE), "-"],
        input=content,
        capture_output=True,
        check=True,
    )
    return np.frombuffer(answer.stdout, np.float32).reshape(-1, channels).astype(np.float64)


def frequency_of(key: float) -> float:
    return 440 * 2 ** ((key - 69) / 12)


def levels(mono: np.ndarray, window: int) -> np.ndarray:
    count = len(mono) // window
    return np.sqrt((mono[: count * window].reshape(count, window) ** 2).mean(1) + 1e-14)


def filtered(pcm: np.ndarray, key: int, soften: float) -> np.ndarray:
    """Without the rumble under the note, and less sharp above it."""
    frequencies = np.maximum(np.fft.rfftfreq(len(pcm), 1 / RATE), 1)
    gain = 1 / (1 + (0.6 * frequency_of(key) / frequencies) ** 6)
    gain *= 10 ** (-soften / 20 / (1 + (3800 / frequencies) ** 3))
    return np.fft.irfft((np.fft.rfft(pcm, axis=0).T * gain).T, len(pcm), axis=0)


def from_its_start(pcm: np.ndarray, below_peak: float, lead: float) -> np.ndarray:
    level = levels(pcm.mean(1), 88)
    start = int(np.argmax(level > level.max() * 10 ** (below_peak / 20))) * 88
    pcm = pcm[max(0, start - int(lead * RATE)) :].copy()
    ramp = int(lead * RATE)
    pcm[:ramp] *= np.linspace(0, 1, ramp)[:, None]
    return pcm


def faded_out(pcm: np.ndarray, seconds: float) -> np.ndarray:
    count = min(len(pcm), int(seconds * RATE))
    pcm[-count:] *= (np.cos(np.linspace(0, np.pi, count)) * 0.5 + 0.5)[:, None]
    return pcm


def cents_off(pcm: np.ndarray, key: int, partials: tuple[int, ...] = (1, 2, 3)) -> float:
    """How far from its key it sounds, going by these partials. The first
    second counts double: most notes are not longer."""
    mono = pcm.mean(1)
    window = min(16384, len(mono) // 2 * 2)
    begin = min(int(0.1 * RATE), len(mono) - window)
    offs = []
    for at in range(begin, len(mono) - window + 1, window // 2):
        power = np.abs(np.fft.rfft(mono[at : at + window] * np.hanning(window), 1 << 18)) ** 2
        step = RATE / (1 << 18)
        for partial in partials:
            around = frequency_of(key) * partial
            low, high = int(around * 0.96 / step), int(around * 1.04 / step)
            if high >= len(power):
                continue
            band = power[low:high]
            band = np.where(band > band.max() * 0.1, band, 0)
            heard = (band * np.arange(low, high)).sum() / band.sum() * step
            offs.append(1200 * np.log2(heard / around))
    first = offs[: len(partials) * max(1, round(RATE / (window // 2)))]
    return (2 * np.mean(first) + np.mean(offs)) / 3


def sounds_an_octave_lower(pcm: np.ndarray, key: int) -> bool:
    """Whether it has the partials that only the note an octave lower has."""
    mono = pcm.mean(1)
    loudest = int(np.argmax(levels(mono, 441))) * 441
    piece = mono[loudest : loudest + 32768]
    power = np.abs(np.fft.rfft(piece * np.hanning(len(piece)), 1 << 18)) ** 2
    step = RATE / (1 << 18)

    def strength(partial: float) -> float:
        around = frequency_of(key) * partial / step
        return power[int(around * 0.98) : int(around * 1.02) + 2].max(initial=0)

    return sum(strength(p) for p in (0.5, 1.5, 2.5, 3.5)) > 0.3 * sum(strength(p) for p in (1, 2, 3, 4))


def looped(pcm: np.ndarray) -> tuple[np.ndarray, tuple[int, int], float]:
    """Cut where it can go round without that being heard: where the waveform is
    the most like what it was earlier on, with the two blended."""
    mono = pcm.mean(1)
    blend = int(0.15 * RATE)
    best = (-9.0, 0, 0, 0.0)
    length = len(mono)
    room = min(1.0, max(0.25, (length / RATE - 1.2) / 3))
    for begin in np.arange(room, room * 2.6, 0.1):
        start = int(begin * RATE)
        low = start + int(max(0.5, min(1.2, room * 1.2)) * RATE)
        high = min(length - int(min(0.4, room * 0.4) * RATE), start + int(3.2 * RATE))
        if start < blend or high - low < RATE // 10:
            continue
        template = mono[start - blend : start]
        searched = mono[low - blend : high]
        size = 1 << int(np.ceil(np.log2(len(searched) + blend)))
        product = np.fft.rfft(searched, size) * np.conj(np.fft.rfft(template, size))
        likeness = np.fft.irfft(product, size)[: high - low]
        running = np.concatenate([[0], np.cumsum(searched**2)])
        power = running[blend : blend + high - low] - running[: high - low]
        likeness = likeness / np.sqrt(power * (template**2).sum() + 1e-20)
        difference = np.abs(10 * np.log10(power / (template**2).sum() + 1e-12))
        score = likeness - 0.04 * difference
        at = int(score.argmax())
        if score[at] > best[0]:
            best = (score[at], start, low + at, likeness[at])
    _, start, end, likeness = best
    if end == 0:
        raise ValueError(f"too short to loop: {length / RATE:.1f} s")
    turn = np.linspace(0, np.pi / 2, blend)
    out, into = np.cos(turn), np.sin(turn)
    level = 1 / np.sqrt(out**2 + into**2 + 2 * out * into * max(likeness, 0))
    pcm = pcm[: end + 64].copy()
    pcm[end - blend : end] = ((pcm[end - blend : end].T * out + pcm[start - blend : start].T * into) * level).T
    pcm[end : end + 64] = pcm[start : start + 64]
    return pcm, (start, end), likeness


def prepared(job: tuple[Recordings, int, str, str]) -> tuple[np.ndarray, int, tuple[int, int] | None, str, bool]:
    recordings, key, name, path = job
    pcm = decode(Path(path).read_bytes(), 2)
    loop, cents, note = None, 0.0, ""
    lower = recordings.tuned_by == 1 and sounds_an_octave_lower(pcm, key)
    if recordings.shape == "sustained":
        pcm = from_its_start(filtered(pcm, key, recordings.soften), -24, 0.004)
        pcm, loop, likeness = looped(pcm)
        cents = cents_off(pcm, key)
        measured, target = 0.4, -19.0
        note = f"loop {(loop[1] - loop[0]) / RATE:.1f} s, likeness {likeness:.2f}"
    elif recordings.shape == "short":
        pcm = from_its_start(filtered(pcm, key, recordings.soften), -28, 0.004)
        level = levels(pcm.mean(1), 441)
        last = int(np.nonzero(level > level.max() * 0.004)[0][-1]) * 441
        pcm = faded_out(pcm[: min(last, int(1.6 * RATE))].copy(), 0.15)
        cents = cents_off(pcm[: int(0.6 * RATE)], key)
        measured, target = 0.12, -19.0
    else:
        pcm = from_its_start(pcm, -34, 0.002)
        seconds = float(np.interp(key, [24, 48, 72, 96, 108], [9, 8, 6, 3, 2]))
        pcm = faded_out(pcm[: int(seconds * RATE)].copy(), 1.2 if key < 90 else 0.5)
        if recordings.keys:
            cents = 100 * (key_of(recordings, name) - key)
        elif recordings.tuned_by:
            cents = cents_off(pcm[:RATE], key, (recordings.tuned_by,))
        measured, target = 0.4, -19.0 - max(0, key - 72) * 0.12

    power = (pcm**2).mean(1)
    window = min(int(measured * RATE), len(power) - 1)
    running = np.concatenate([[0], np.cumsum(power)])
    level = np.sqrt(((running[window:] - running[:-window]) / window).max())
    pcm = pcm * min(10 ** (target / 20) / level, 0.97 / np.abs(pcm).max())
    if np.allclose(pcm[:, 0], pcm[:, 1], atol=1e-4):
        pcm = pcm[:, :1]
    # A recording this far off is a different note than its name says.
    if abs(cents) > 60:
        note += " SUSPICIOUS TUNING"
    report = f"    {name}: key {key}, {cents:+.0f} cents, {len(pcm) / RATE:.1f} s, {pcm.shape[1]} ch, {note}"
    return pcm, round(np.clip(-cents, -99, 99)), loop, report, lower


# ------------------------------------------------------------------ sound font


def generator(number: int, value: int) -> bytes:
    return struct.pack("<Hh", number, value)


def between(number: int, low: int, high: int) -> bytes:
    return struct.pack("<HBB", number, low, high)


def timecents(seconds: float) -> int:
    return round(1200 * np.log2(seconds))


def add_recordings(font: SoundFont, bank: str, sets: tuple[Recordings, ...]) -> list[str]:
    chosen = {}
    for recordings in sets:
        for key, low, high, path in choose(recordings):
            chosen.setdefault(key, []).append((recordings, low, high, path))
    # Where two folders have the same key, the first one goes.
    chosen = {key: [take for take in takes if take[0] is takes[0][0]] for key, takes in chosen.items()}

    keys = sorted(chosen)
    jobs = [(key, *take) for key in keys for take in chosen[key]]
    with ThreadPoolExecutor(12) as pool:
        files = list(pool.map(lambda job: fetch(job[1].source, job[4]), jobs))
    with ProcessPoolExecutor(6) as pool:
        made = list(
            pool.map(
                prepared,
                [(job[1], job[0], job[4].rpartition("/")[2], str(file)) for job, file in zip(jobs, files)],
            )
        )

    for recordings in sets:
        lower = [take[4] for job, take in zip(jobs, made) if job[1] is recordings]
        if sum(lower) > len(lower) / 2:
            raise ValueError(f"{recordings.folder} sounds an octave lower than it says")

    zones, legato, reports = [], [], []
    for (key, recordings, low, high, _), (pcm, cents, loop, report, _) in zip(jobs, made):
        reports.append(report)
        at = keys.index(key)
        lowest = 0 if at == 0 else (keys[at - 1] + key) // 2 + 1
        highest = 127 if at == len(keys) - 1 else (key + keys[at + 1]) // 2
        for channel in range(pcm.shape[1]):
            sample = len(font.samples)
            font.samples.append(Sample(pcm[:, channel], key, cents, loop))
            pan = (
                0
                if pcm.shape[1] == 1
                else (-1 if channel == 0 else 1) * (350 if recordings.shape == "ringing" else 250)
            )
            settings = between(KEYS, lowest, highest) + between(VELOCITIES, low, high)
            settings += generator(PAN, pan)
            settings += generator(REVERB, 140 if recordings.shape == "ringing" else 280)
            release = recordings.release
            if recordings.shape == "short":
                release = 0.4
            elif recordings.shape == "ringing" and key >= 90:
                release = max(release, 1.5)
            settings += generator(RELEASE, timecents(release))
            looping = generator(LOOPS, 1) if loop else b""
            zones.append((settings + looping, sample))
            if loop:
                # Without the attack, so that it goes on from the note before.
                skipped = generator(START_OFFSET, min(int(0.18 * RATE), loop[0] - 64)) + generator(
                    ATTACK, timecents(0.06)
                )
                legato.append((settings + skipped + looping, sample))
    for name, made_zones in ((bank, zones), ("legato", legato)):
        if made_zones:
            font.presets[BANKS[name]] = [(b"", len(font.instruments))]
            font.instruments.append(made_zones)
    return reports


def chunks_of(content: bytes) -> dict[bytes, bytes]:
    chunks = {}

    def walk(at: int, end: int) -> None:
        while at < end:
            name, size = content[at : at + 4], struct.unpack_from("<I", content, at + 4)[0]
            if name in (b"RIFF", b"LIST"):
                walk(at + 12, at + 8 + size)
            else:
                chunks[name] = content[at + 8 : at + 8 + size]
            at += 8 + size + (size & 1)

    walk(0, len(content))
    return chunks


def add_preset(font: SoundFont, preset: Preset) -> list[str]:
    file = download(SOUND_FONT_URL, DOWNLOADS / "musescore" / "MS Basic.sf3")
    content = file.read_bytes()
    if hashlib.sha256(content).hexdigest() != SOUND_FONT_SHA256:
        raise ValueError(f"{file} is not the sound font this was written for")
    chunks = chunks_of(content)

    def records(name: bytes, layout: str) -> list[tuple]:
        return list(struct.iter_unpack(layout, chunks[name]))

    headers = records(b"shdr", "<20sIIIIIBbHH")
    presets, preset_bags, preset_generators = (
        records(b"phdr", "<20sHHHIII"),
        records(b"pbag", "<HH"),
        records(b"pgen", "<HH"),
    )
    instruments, bags, generators = records(b"inst", "<20sH"), records(b"ibag", "<HH"), records(b"igen", "<HH")

    def zones_of(bag_list, generator_list, first: int, last: int, target: int):
        """The generators of every zone with those that go for all in front."""
        shared = []
        for bag in range(first, last):
            zone = generator_list[bag_list[bag][0] : bag_list[bag + 1][0]]
            if any(number == target for number, _ in zone):
                own = {number for number, _ in zone}
                yield [g for g in shared if g[0] not in own and g[0] not in (KEYS, VELOCITIES)], zone
            elif bag == first:
                shared = zone

    def packed(shared, zone, target: int) -> bytes:
        ranges = [g for g in zone if g[0] in (KEYS, VELOCITIES)]
        ranges += [g for g in shared if g[0] in (KEYS, VELOCITIES) and g[0] not in {r[0] for r in ranges}]
        others = [g for g in [*shared, *zone] if g[0] not in (KEYS, VELOCITIES, target)]
        ranges.sort()
        return b"".join(struct.pack("<HH", *g) for g in [*ranges, *others])

    sample_numbers: dict[int, int] = {}
    instrument_numbers: dict[int, int] = {}
    at = next(i for i, p in enumerate(presets) if (p[1], p[2]) == (preset.program, preset.bank))
    zones = []
    for shared, zone in zones_of(preset_bags, preset_generators, presets[at][3], presets[at + 1][3], INSTRUMENT):
        source = dict(zone)[INSTRUMENT]
        if source not in instrument_numbers:
            made = []
            for i_shared, i_zone in zones_of(
                bags, generators, instruments[source][1], instruments[source + 1][1], SAMPLE
            ):
                number = dict(i_zone)[SAMPLE]
                if number not in sample_numbers:
                    sample_numbers[number] = len(font.samples)
                    font.samples.append(sample_of(headers[number], chunks[b"smpl"]))
                made.append((packed(i_shared, i_zone, SAMPLE), sample_numbers[number]))
            instrument_numbers[source] = len(font.instruments)
            font.instruments.append(made)
        zones.append((packed(shared, zone, INSTRUMENT), instrument_numbers[source]))
    font.presets[0] = zones
    name = presets[at][0].split(b"\0")[0].decode("latin1")
    return [f"    {name}: {len(font.samples)} recordings"]


def sample_of(header: tuple, recordings: bytes) -> Sample:
    name, start, end, loop_start, loop_end, rate, key, cents, _, _ = header
    # ffmpeg leaves out the first samples of a vorbis file, which would shift
    # the loop.
    pcm, stored_rate = soundfile.read(io.BytesIO(recordings[start:end]), dtype="float32")
    if stored_rate != rate or loop_end > len(pcm):
        raise ValueError(f"the loop of {name} is not in its recording")
    if rate != RATE:
        raw = ("-f", "f32le", "-ar", str(rate), "-ac", "1")
        pcm = decode(pcm.tobytes(), 1, *raw)[:, 0]
    scale = RATE / rate
    loop = None
    if loop_end > loop_start + 1:
        # Written out until it is long enough for the compression not to be
        # heard going round.
        begin, finish = round(loop_start * scale), min(round(loop_end * scale), len(pcm))
        period = finish - begin
        times = max(1, int(np.ceil(0.4 * RATE / period)))
        once = pcm[begin:finish]
        pcm = np.concatenate([pcm[:begin], np.tile(once, times), once[: min(64, period)]])
        loop = (begin, begin + period * times)
    return Sample(pcm, key, cents, loop)


def chunk(name: bytes, content: bytes) -> bytes:
    return name + struct.pack("<I", len(content)) + content + (b"\0" if len(content) & 1 else b"")


def around_recordings(name: str, font: SoundFont) -> tuple[bytes, bytes, list[int], int]:
    """The sound font before and after its recordings, with where each of them
    has to go in between, and how many samples that is in all."""
    positions, at, headers = [], 0, b""
    for number, sample in enumerate(font.samples):
        count = len(sample.pcm)
        positions.append(at)
        start, end = sample.loop or (0, count - 1)
        headers += struct.pack(
            "<20sIIIIIBbHH",
            f"{name[:12]}{number}".encode(),
            at,
            at + count,
            at + start,
            at + end,
            RATE,
            sample.key,
            sample.cents,
            0,
            1,
        )
        at += count + 64
    headers += struct.pack("<20sIIIIIBbHH", b"EOS", 0, 0, 0, 0, 0, 0, 0, 0, 0)

    def written(lists: list[list[tuple[bytes, int]]], target: int) -> tuple[list[int], bytes, bytes]:
        firsts, bags, content = [], b"", b""
        for zones in lists:
            firsts.append(len(bags) // 4)
            for settings, number in zones:
                bags += struct.pack("<HH", len(content) // 4, 0)
                content += settings + struct.pack("<HH", target, number)
        firsts.append(len(bags) // 4)
        return firsts, bags + struct.pack("<HH", len(content) // 4, 0), content + b"\0" * 4

    first_bags, bags, generators = written(font.instruments, SAMPLE)
    instruments = b"".join(
        struct.pack("<20sH", f"{name[:12]}{i}".encode(), first) for i, first in enumerate(first_bags[:-1])
    )
    instruments += struct.pack("<20sH", b"EOI", first_bags[-1])
    banks = sorted(font.presets)
    first_presets, preset_bags, preset_generators = written([font.presets[bank] for bank in banks], INSTRUMENT)
    presets = b"".join(
        struct.pack("<20sHHHIII", f"{name[:12]}{bank}".encode(), 0, bank, first, 0, 0, 0)
        for bank, first in zip(banks, first_presets)
    )
    presets += struct.pack("<20sHHHIII", b"EOP", 0, 0, first_presets[-1], 0, 0, 0)

    nothing = b"\0" * 10
    tail = chunk(
        b"LIST",
        b"pdta"
        + chunk(b"phdr", presets)
        + chunk(b"pbag", preset_bags)
        + chunk(b"pmod", nothing)
        + chunk(b"pgen", preset_generators)
        + chunk(b"inst", instruments)
        + chunk(b"ibag", bags)
        + chunk(b"imod", nothing)
        + chunk(b"igen", generators)
        + chunk(b"shdr", headers),
    )
    title = name.encode() + b"\0" * (2 - len(name) % 2)
    info = chunk(
        b"LIST",
        b"INFO" + chunk(b"ifil", struct.pack("<HH", 2, 1)) + chunk(b"isng", b"EMU8000\0") + chunk(b"INAM", title),
    )
    size = at * 2
    data = b"LIST" + struct.pack("<I", 12 + size) + b"sdta" + b"smpl" + struct.pack("<I", size)
    head = b"RIFF" + struct.pack("<I", 4 + len(info) + len(data) + size + len(tail)) + b"sfbk" + info + data
    return head, tail, positions, at


# ------------------------------------------------------------------ files


def compressed(sample: Sample) -> bytes:
    pcm = np.concatenate([np.zeros(START_AT), sample.pcm, np.zeros(1600)])
    pcm[CLICK_AT] = 0.9
    return subprocess.run(
        ["ffmpeg", "-v", "error", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-"]
        + ["-c:a", "libmp3lame", "-b:a", BITRATE, "-map_metadata", "-1", "-id3v2_version", "0", "-f", "mp3", "-"],
        input=pcm.astype(np.float32).tobytes(),
        capture_output=True,
        check=True,
    ).stdout


def sources_of(name: str) -> list[str]:
    instrument = INSTRUMENTS[name]
    used = []
    for part in (instrument.sustained, instrument.staccato, instrument.pizzicato):
        used += ["musescore"] if isinstance(part, Preset) else [recordings.source for recordings in part]
    return list(dict.fromkeys(used))


def credit_of(source: str) -> dict:
    credit = SOURCES[source]
    text = (HERE / "licences" / credit.licence_file).read_text().strip()
    made = {
        "title": credit.title,
        "makers": list(credit.makers),
        "source": credit.url,
        "licence": credit.licence,
        "licenceText": text,
        "changes": credit.changes,
    }
    if not all(made.values()):
        raise ValueError(f"the credit of {source} is not complete")
    return made


def build(name: str) -> str:
    instrument = INSTRUMENTS[name]
    font = SoundFont()
    if isinstance(instrument.sustained, Preset):
        report = add_preset(font, instrument.sustained)
    else:
        report = add_recordings(font, "sustained", instrument.sustained)
    for bank, sets in (("staccato", instrument.staccato), ("pizzicato", instrument.pizzicato)):
        if sets:
            report += add_recordings(font, bank, sets)

    head, tail, positions, total = around_recordings(name, font)
    with ThreadPoolExecutor(8) as pool:
        mp3s = list(pool.map(compressed, font.samples))
    listed, at = [], 0
    for sample, position, mp3 in zip(font.samples, positions, mp3s):
        entry = {"position": position, "frames": len(sample.pcm), "offset": at, "length": len(mp3)}
        if sample.loop:
            entry |= {"loopStart": sample.loop[0], "loopEnd": sample.loop[1]}
        listed.append(entry)
        at += len(mp3)
    header = json.dumps(
        {
            "format": FORMAT,
            "credits": [credit_of(source) for source in sources_of(name)],
            "gain": round(10 ** (instrument.gain / 20), 4),
            "head": len(head),
            "tail": len(tail),
            "totalFrames": total,
            "clickToStart": START_AT - CLICK_AT,
            "samples": listed,
        },
        separators=(",", ":"),
    ).encode()
    OUTPUT.mkdir(parents=True, exist_ok=True)
    file = OUTPUT / f"{name}.sound"
    file.write_bytes(b"SNDS" + struct.pack("<I", len(header)) + header + head + tail + b"".join(mp3s))
    line = (
        f"{name}: {file.stat().st_size / 1e6:.1f} MB, {total * 2 / 1e6:.0f} MB in memory, {len(font.samples)} samples"
    )
    return "\n".join([line, *report])


def credits_file() -> str:
    text = "# Credits\n\nThe instruments are made from these recordings.\n"
    for source in SOURCES:
        credit = credit_of(source)
        names = [name for name in INSTRUMENTS if source in sources_of(name)]
        text += f"\n## {credit['title']}\n\n"
        text += f"- By: {', '.join(credit['makers'])}\n- Found at: {credit['source']}\n- Licence: {credit['licence']}\n"
        text += f"- Changes: {credit['changes']}\n- Used for: {', '.join(names)}\n\n```\n{credit['licenceText']}\n```\n"
    return text


def pack() -> None:
    """One archive, the same to the byte when nothing in it changed."""
    (OUTPUT / "CREDITS.md").write_text(credits_file())
    content = io.BytesIO()
    with tarfile.open(fileobj=content, mode="w") as archive:
        for file in [*sorted(OUTPUT / f"{name}.sound" for name in INSTRUMENTS), OUTPUT / "CREDITS.md"]:
            entry = tarfile.TarInfo(file.name)
            entry.size, entry.mode = file.stat().st_size, 0o644
            with file.open("rb") as opened:
                archive.addfile(entry, opened)
    packed = gzip.compress(content.getvalue(), 6, mtime=0)
    target = WORK / "sounds.tar.gz"
    target.write_bytes(packed)
    print(f"{target}: {len(packed) / 1e6:.1f} MB, sha256 {hashlib.sha256(packed).hexdigest()}")


def main() -> None:
    names = sys.argv[1:] or list(INSTRUMENTS)
    unknown = [name for name in names if name not in INSTRUMENTS]
    if unknown:
        sys.exit(f"no such instrument: {', '.join(unknown)}")
    for name in names:
        print(build(name), flush=True)
    if not sys.argv[1:]:
        pack()


if __name__ == "__main__":
    main()
