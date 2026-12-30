#!/usr/bin/env python3
"""Cut Red Moon's kit, keys and guitar from the CC0 sample libraries (ADR 0357).

The sounds were chosen by ear from comparison files on 2026-12-11. This turns the chosen recordings
into the files the app reads, named the way the recording brief names them (ADR 0327), so the audition
screen can play them on the metronome's clock: `kick_m_2.wav`, `keys_fs3_h.wav`, `bb2_s.wav`.

Every file is mono, 44.1 kHz, 16-bit, starts 3 ms before its attack and ends in a fade (the guitar's
B-flat 5 and C6 in their recordings' own), and every note is in tune with its name. Nothing is written
unless every file passes the checks the phone's audition screen makes. Beside them,
`provenance.json` names the library, the file and the licence each one was made from: the app credits
every source, and a shipped file has to be traceable to the recording it came from.

The libraries live in a staging folder outside the repo; ADR 0357 says where each came from and gives
its checksum. These files are made from them, so they stay out of the repo too until the slice that
ships them decides how they're bundled. The script refuses an output folder inside the repo.

Usage:
    scripts/cut-sounds.py [SOURCES] [OUT]
        SOURCES  the staging folder (default ~/Documents/redmoon-sound-sources)
        OUT      where the files go (default SOURCES/cut). A folder from an earlier cut is replaced.

Then AirDrop OUT's folders to the phone and add them in Settings > Developer > Audition recordings.

Needs numpy (`python3 -m pip install numpy`) and /usr/bin/afconvert (macOS).
"""

import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import wave
from datetime import date

try:
    import numpy as np
except ImportError:
    sys.exit("cut-sounds.py needs numpy: python3 -m pip install numpy")

RATE = 44_100
CEILING_DB = -1.0           # the loudest file of each set peaks here; AAC can add 0.4 dB (ADR 0327)
REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

LIBRARIES = {
    "virtuosity": {"title": "Virtuosity Drums", "by": "Versilian Studios", "version": "0.925",
                   "licence": "CC0 1.0", "url": "https://github.com/sfzinstruments/virtuosity_drums",
                   "folder": "virtuosity-drums/extracted"},
    "bigrusty": {"title": "Big Rusty Drums", "by": "Karoryfer Samples", "version": "1.100",
                 "licence": "CC0 1.0", "url": "https://github.com/sfzinstruments/karoryfer.big-rusty-drums",
                 "folder": "big-rusty-drums/extracted"},
    "vcsl": {"title": "VCSL, the Versilian Community Sample Library", "by": "Versilian Studios",
             "version": "master, 2026-01-14", "licence": "CC0 1.0", "url": "https://github.com/sgossner/VCSL",
             "folder": "vcsl-percussion"},
    "metapiano": {"title": "Meta Piano (Meta Open Sound)", "by": "Meta Platforms", "version": "1.0.0",
                  "licence": "CC0 1.0", "url": "https://github.com/facebookincubator/Meta-open-sound",
                  "folder": "meta-piano/extracted"},
    "metaguitar": {"title": "Meta Steel Guitar (Meta Open Sound)", "by": "Meta Platforms", "version": "1.0.0",
                   "licence": "CC0 1.0", "url": "https://github.com/facebookincubator/Meta-open-sound",
                   "folder": "meta-steel-guitar/extracted"},
}


# ---------------------------------------------------------------- reading and shaping


class Sources:
    """Reads the libraries' files as mono float at 44.1 kHz, decoded once by afconvert and cached."""

    def __init__(self, root, cache):
        self.root, self.cache = root, cache
        os.makedirs(cache, exist_ok=True)

    def path(self, library, relative):
        return os.path.join(self.root, LIBRARIES[library]["folder"], relative)

    def load(self, library, relative):
        source = self.path(library, relative)
        if not os.path.exists(source):
            sys.exit(f"missing source file: {source}")
        stat = os.stat(source)
        key = hashlib.sha1(f"{source}|{stat.st_size}|{stat.st_mtime_ns}".encode()).hexdigest()[:24]
        decoded = os.path.join(self.cache, key + ".wav")
        if not os.path.exists(decoded):
            subprocess.run(["/usr/bin/afconvert", "-f", "WAVE", "-d", "LEI16@44100", source, decoded],
                           check=True, capture_output=True)
        with wave.open(decoded, "rb") as w:
            if w.getframerate() != RATE or w.getsampwidth() != 2:
                sys.exit(f"unexpected decode of {source}")
            channels = w.getnchannels()
            audio = np.frombuffer(w.readframes(w.getnframes()), dtype="<i2").astype(np.float64) / 32768
        return audio.reshape(-1, channels).mean(axis=1) if channels > 1 else audio


def trim_start(audio):
    """Start 3 ms before the first sample within 24 dB of the peak, with a 1 ms fade-in: so every file
    starts at 3 ms by the audition's own measure. A distant mic hears a hit late, and recordings carry
    different lead-ins; left in, a sound lands late. The comparisons trimmed at 30 dB, and three sounds
    kept a quiet lead-in that way: the foot hat a tick 24 ms before its chick, a shaker stroke a slow rise,
    and the guitar 10 to 35 ms of pick scrape at about -28 dB before the string sounds."""
    peak = np.max(np.abs(audio)) or 1.0
    start = max(0, int(np.argmax(np.abs(audio) >= peak * 10 ** (-24 / 20))) - int(0.003 * RATE))
    out = audio[start:].copy()
    ramp = min(len(out), int(0.001 * RATE))
    out[:ramp] *= np.linspace(0.0, 1.0, ramp)
    return out


def trim_end(audio, below_db, longest, fade):
    """End where the sound last rises above `below_db` under its peak (or at `longest` seconds), then fade."""
    running = np.concatenate([[0.0], np.cumsum(np.abs(audio))])
    envelope = (running[441:] - running[:-441]) / 441   # a 10 ms moving average
    loud = np.nonzero(envelope > np.max(envelope) * 10 ** (below_db / 20))[0]
    end = min(len(audio), (loud[-1] if len(loud) else 0) + int(fade * RATE), int(longest * RATE))
    out = audio[:end].copy()
    ramp = min(len(out), int(fade * RATE))
    out[len(out) - ramp:] *= np.linspace(1.0, 0.0, ramp)
    return out


def decay_out(audio, seconds):
    """Fade the last `seconds` the way a sound dies away, falling 60 dB evenly in decibels: for a recording
    that stops while it is still sounding. A straight fade this short leaves the last 10 ms loud enough to
    hear the cut, which the audition flags; this one is 40 dB down by then."""
    ramp = min(len(audio), int(seconds * RATE))
    out = audio.copy()
    out[len(out) - ramp:] *= 10 ** (np.linspace(0.0, -60.0, ramp) / 20)
    return out


def k_weighting(frequencies):
    """|H| of ITU-R BS.1770's two pre-filter stages at 44.1 kHz."""
    def biquad(shelf, centre, q, gain_db=0.0):
        a_, w0 = 10 ** (gain_db / 40), 2 * np.pi * centre / RATE
        alpha, c = np.sin(w0) / (2 * q), np.cos(w0)
        if shelf:
            b = [a_ * ((a_ + 1) + (a_ - 1) * c + 2 * np.sqrt(a_) * alpha), -2 * a_ * ((a_ - 1) + (a_ + 1) * c),
                 a_ * ((a_ + 1) + (a_ - 1) * c - 2 * np.sqrt(a_) * alpha)]
            a = [(a_ + 1) - (a_ - 1) * c + 2 * np.sqrt(a_) * alpha, 2 * ((a_ - 1) - (a_ + 1) * c),
                 (a_ + 1) - (a_ - 1) * c - 2 * np.sqrt(a_) * alpha]
        else:
            b, a = [(1 + c) / 2, -(1 + c), (1 + c) / 2], [1 + alpha, -2 * c, 1 - alpha]
        z = np.exp(-1j * 2 * np.pi * frequencies / RATE)
        return np.abs((b[0] + b[1] * z + b[2] * z ** 2) / (a[0] + a[1] * z + a[2] * z ** 2))
    return biquad(True, 1681.9744509555319, 0.7071752369554193, 3.99984385397) * \
        biquad(False, 38.13547087613982, 0.5003270373253953)


def hit_loudness(audio):
    """How loud a one-shot is to the ear: K-weighted (BS.1770) energy over its first 400 ms, in LUFS.
    Plain RMS is the wrong yardstick: a kick's low end dominates it while the ear barely hears it, which
    is how the first comparison files came out 1 to 8 dB uneven (ADR 0357)."""
    window = np.zeros(int(0.4 * RATE))
    window[:min(len(audio), len(window))] = audio[:len(window)]
    weighted = np.fft.irfft(np.fft.rfft(window) * k_weighting(np.fft.rfftfreq(len(window), 1 / RATE)), len(window))
    return -0.691 + 10 * np.log10(np.mean(weighted ** 2) + 1e-20)


# ---------------------------------------------------------------- drums

LEVELS = {"s": 0.15, "m": 0.55, "h": 0.95}   # where soft, medium and hard sit in a piece's recorded layers


def layered(sources, library, folder, pattern):
    """{layer: [relative paths in take order]} for the files in a library folder matching `pattern`."""
    directory = sources.path(library, folder)
    found = {}
    for name in sorted(os.listdir(directory)):
        match = re.match(pattern, name, re.I)
        if match:
            layer, take = int(match.group("layer")), int(match.group("take") or 1)
            found.setdefault(layer, []).append((take, f"{folder}/{name}"))
    if not found:
        sys.exit(f"nothing matched {pattern} in {directory}")
    return {layer: [path for _, path in sorted(takes)] for layer, takes in sorted(found.items())}


def pick_layer(layers, level):
    keys = sorted(layers)
    return keys[round(LEVELS[level] * (len(keys) - 1))]


def take_slots(layers, layer, wanted):
    """(layer, take index) pairs for `wanted` takes: the layer's own takes first, then its neighbours'
    first takes when it has too few (a piece recorded without alternate takes, such as the snare)."""
    keys = sorted(layers)
    slots = [(layer, index) for index in range(len(layers[layer]))][:wanted]
    position = keys.index(layer)
    for step in (1, -1, 2, -2, 3, -3):
        if len(slots) >= wanted:
            break
        if 0 <= position + step < len(keys):
            slots.append((keys[position + step], 0))
    if len(slots) < wanted:
        sys.exit(f"only {len(slots)} takes for layer {layer}")
    return slots


def virtuosity(sources, piece, articulation, close_mic):
    """Virtuosity's close sound, as chosen in the comparisons: the drum's own mic, where it has one, with
    the overheads under it at 0.7."""
    def mic(name):
        return layered(sources, "virtuosity", f"Samples/{name}/{piece}",
                       rf"^{name}_{piece}_{articulation}_vl(?P<layer>\d+)(?:_rr(?P<take>\d+))?\.(flac|wav)$")
    if close_mic:
        return [("virtuosity", mic(close_mic), 1.0), ("virtuosity", mic("oh"), 0.7)]
    return [("virtuosity", mic("oh"), 1.0)]


def big_rusty_kick(sources):
    """Big Rusty's 24-inch kick, its close mic with the overheads under it at 0.7."""
    def mic(name):
        return layered(sources, "bigrusty", f"Samples/kick_24/kick/{name}",
                       r"^k_vl(?P<layer>\d+)(?:_rr(?P<take>\d+))?\.(flac|wav)$")
    return [("bigrusty", mic("kick"), 1.0), ("bigrusty", mic("oh"), 0.7)]


def kit(sources):
    """The kit pieces: (mic components, takes per layer). Virtuosity close for every piece; the kick
    changes with the groove, Big Rusty's on the rock side (`kick`), Virtuosity's own on the jazz side
    (`kick_jazz`). Four takes where a piece repeats fastest, two elsewhere."""
    return {
        "kick": (big_rusty_kick(sources), 2),
        "kick_jazz": (virtuosity(sources, "kick", "snoff", "kickmic"), 2),
        "snare": (virtuosity(sources, "snare", "center", "snaremic"), 2),
        "xstick": (virtuosity(sources, "snare", "crossstick", "snaremic"), 2),
        "hat_closed": (virtuosity(sources, "hh", "closed", None), 4),
        "hat_open": (virtuosity(sources, "hh", "open", None), 2),
        "hat_foot": (virtuosity(sources, "hh", "pedal", None), 2),
        "ride": (virtuosity(sources, "ride", "ride", None), 2),
        "ride_bell": (virtuosity(sources, "ride", "bell", None), 2),
        "crash": (virtuosity(sources, "crash", "crash", None), 2),
        # The producer's fills and grooves play a high tom and a low one (ADR 0425 D3).
        "tom_high": (virtuosity(sources, "htom", "center", None), 2),
        "tom_low": (virtuosity(sources, "ltom", "center", None), 2),
    }


def drum_hit(sources, components, layer, index):
    """One hit: every mic of the piece at the same layer and take, mixed, then started at its attack."""
    parts, mixed = [], []
    for library, layers, gain in components:
        relative = layers[layer][index]
        mixed.append(sources.load(library, relative) * gain)
        parts.append({"library": library, "file": relative, "gain_db": round(20 * np.log10(gain), 2)})
    mix = np.zeros(max(len(audio) for audio in mixed))
    for audio in mixed:
        mix[:len(audio)] += audio
    return trim_start(mix), parts


def drums(sources):
    """{name: (audio, parts, note)} for the kit, the clap and the shaker, before the set's one gain."""
    out = {}
    for piece, (components, takes) in kit(sources).items():
        layers = components[0][1]
        for level in "smh":
            for number, (layer, index) in enumerate(take_slots(layers, pick_layer(layers, level), takes), 1):
                audio, parts = drum_hit(sources, components, layer, index)
                out[f"{piece}_{level}_{number}"] = (audio, parts, f"recorded layer {layer} of {len(layers)}")

    # The clap and the shaker were recorded at one strength, so soft, medium and hard are made by level:
    # each lands as loud to the ear as the snare (clap) or the closed hat (shaker) does at that strength.
    def target(piece, level):
        return np.mean([hit_loudness(out[name][0]) for name in out if name.startswith(f"{piece}_{level}_")])

    claps = "Idiophones/Struck Idiophones/Claps"
    for level, takes in (("h", (1, 2)), ("m", (3, 4)), ("s", (5, 6))):   # a group clap: six different takes
        for number, take in enumerate(takes, 1):
            relative = f"{claps}/Clap_rr{take}.wav"
            audio = trim_start(sources.load("vcsl", relative))
            gain = 10 ** ((target("snare", level) - hit_loudness(audio)) / 20)
            out[f"clap_{level}_{number}"] = (audio * gain, [{"library": "vcsl", "file": relative,
                                                             "gain_db": round(20 * np.log10(gain), 2)}],
                                             "one strength recorded; level matched to the snare's")
    shaker = "Idiophones/Struck Idiophones/Shaker, Small"
    strokes = ["Mid_ShakerHighFaster_Down_rr1", "Mid_ShakerHighFaster_Up_rr1",
               "Mid_ShakerHighFaster_Down_rr2", "Mid_ShakerHighFaster_Up_rr2"]   # takes alternate down and up
    for level in "smh":
        for number, stroke in enumerate(strokes, 1):
            relative = f"{shaker}/{stroke}.wav"
            # VCSL's strokes stop while still sounding (the down strokes 21 and 26 dB under their peak).
            audio = decay_out(trim_start(sources.load("vcsl", relative)), 0.03)
            gain = 10 ** ((target("hat_closed", level) - hit_loudness(audio)) / 20)
            out[f"shaker_{level}_{number}"] = (audio * gain, [{"library": "vcsl", "file": relative,
                                                               "gain_db": round(20 * np.log10(gain), 2)}],
                                               "one strength recorded; level matched to the closed hat's")
    return {name: (trim_end(audio, -60, 8.0, 0.02), parts, note) for name, (audio, parts, note) in out.items()}


# ---------------------------------------------------------------- the audition's measures

# The phone's audition screen (SampleAnalysis.swift) flags a file whose last 10 ms is within 40 dB of its
# peak, which ends in a click, and a note more than 10 cents from its name. These read the same way, so a
# cut that passes `check` shows no warning there.
ABRUPT_TAIL_DB, TUNING_TOLERANCE_CENTS = -40.0, 10.0
NATURALS = {"c": 0, "d": 2, "e": 4, "f": 5, "g": 7, "a": 9, "b": 11}


def tail_db(audio):
    """The last 10 ms's peak against the file's."""
    return 20 * np.log10(max(np.max(np.abs(audio[-int(0.01 * RATE):])), 1e-12) / np.max(np.abs(audio)))


def pitch(audio, expected):
    """The fundamental as the audition's PitchDetector reads it: 8192 samples from a quarter of a second
    after the attack, once a plucked string's sharp start has settled, searched within 4 semitones of
    `expected` by the normalised square difference function. None when the reading isn't clear."""
    onset = int(np.argmax(np.abs(audio) >= np.max(np.abs(audio)) * 10 ** (-24 / 20)))
    start, length = onset + int(0.25 * RATE), 8192
    if start + length > len(audio):
        return None
    x = audio[start:start + length]
    if np.sqrt(np.mean(x ** 2)) < 0.0005:
        return None
    x = x - np.mean(x)
    low, high = expected * 2 ** (-4 / 12), expected * 2 ** (4 / 12)
    max_lag, min_lag = min(length - 1, int(np.ceil(RATE / low))), max(1, int(np.floor(RATE / high)))
    spectrum = np.fft.rfft(x, n=2 * length)
    correlation = np.fft.irfft(spectrum * np.conj(spectrum), n=2 * length)[:max_lag + 1]
    squares = np.cumsum(x ** 2)
    lags = np.arange(max_lag + 1)
    normaliser = squares[length - lags - 1] + squares[-1] - np.concatenate([[0.0], squares[:max_lag]])
    nsdf = np.where(normaliser > 0, 2 * correlation / np.where(normaliser > 0, normaliser, 1), 0.0)
    lobe_end = 1
    while lobe_end <= max_lag and nsdf[lobe_end] > 0:   # past the lobe round no delay at all
        lobe_end += 1
    index, maxima = max(min_lag, lobe_end), []
    if index >= max_lag:
        return None
    while index <= max_lag:                             # the high point of each positive stretch
        if nsdf[index] <= 0:
            index += 1
            continue
        best = index
        while index <= max_lag and nsdf[index] > 0:
            best = index if nsdf[index] > nsdf[best] else best
            index += 1
        maxima.append((best, nsdf[best]))
    if not maxima or max(value for _, value in maxima) < 0.8:
        return None
    lag = next(lag for lag, value in maxima if value >= 0.9 * max(value for _, value in maxima))
    if 0 < lag < max_lag:                               # between samples, through a parabola
        before, peak, after = nsdf[lag - 1], nsdf[lag], nsdf[lag + 1]
        if before - 2 * peak + after != 0:
            lag = lag + 0.5 * (before - after) / (before - 2 * peak + after)
    frequency = RATE / lag
    return frequency if low <= frequency <= high else None


def cents_off(audio, midi):
    """How far a note sits from `midi` at A = 440, in cents (sharp is positive), or None."""
    expected = 440 * 2 ** ((midi - 69) / 12)
    found = pitch(audio, expected)
    return None if found is None else 1200 * np.log2(found / expected)


def midi_of(note):
    """The brief's spelling of a note: `bb2`, `cs4`, `e3`. Middle C is `c4`, 60."""
    offset = {"b": -1, "s": 1}[note[1]] if len(note) == 3 else 0
    return (int(note[-1]) + 1) * 12 + NATURALS[note[0]] + offset


# ---------------------------------------------------------------- keys

KEYS_NOTES = range(36, 85, 3)            # C2 to C6 a minor third apart: the brief's 17 keys notes
KEYS_LAYERS = {"s": 2, "m": 3, "h": 4}   # Meta Piano's 4 strengths; the quietest, a whisper, is left out
SPELLING = {0: ("c", "C"), 1: ("cs", "Cs"), 3: ("eb", "Ds"), 4: ("e", "E"), 6: ("fs", "Fs"), 7: ("g", "G"),
            9: ("a", "A"), 10: ("bb", "As")}   # pitch class: (the brief's spelling, Meta's)
# The gentle treatment Tomisin chose (comparison piano/07, which sounds like 05): the top rolled off from
# 4 kHz, the bottom from 75 Hz, and a little saturation, built into each note. Saturation meets each note
# at the level it had in that comparison, where 0.859 (on the raw files, decoded as here) met the curve at 0.7.
GENTLE_LOW_PASS, GENTLE_HIGH_PASS, GENTLE_DRIVE, SATURATION_REF = 4000, 75, 1.3, 0.859


def gentle(audio):
    padded = np.concatenate([audio, np.zeros(int(0.5 * RATE))])   # room for the filter's tail
    frequencies = np.fft.rfftfreq(len(padded), 1 / RATE)
    shape = 1 / np.sqrt(1 + (frequencies / GENTLE_LOW_PASS) ** 4) / \
        np.sqrt(1 + (GENTLE_HIGH_PASS / np.maximum(frequencies, 1)) ** 4)
    toned = np.fft.irfft(np.fft.rfft(padded) * shape, n=len(padded))
    return np.tanh(GENTLE_DRIVE * toned / SATURATION_REF * 0.7) / np.tanh(GENTLE_DRIVE)


def note_name(midi):
    return SPELLING[midi % 12], midi // 12 - 1


def keys(sources):
    out = {}
    for midi in KEYS_NOTES:
        (brief, meta), octave = note_name(midi)
        for level, velocity in KEYS_LAYERS.items():
            relative = f"INSPiano_Vel0{velocity}_{meta}{octave}_01.wav"
            audio = trim_end(gentle(trim_start(sources.load("metapiano", relative))), -50, 6.0, 0.4)
            out[f"keys_{brief}{octave}_{level}"] = (audio, [{"library": "metapiano", "file": relative,
                                                             "gain_db": 0.0}],
                                                    f"recorded strength {velocity} of 4; gentle tone built in")
    return out


# ---------------------------------------------------------------- guitar

# The brief's 14 notes, E2 to G5 a minor third apart, each from the string it sits on in open position.
GUITAR_NOTES = [(40, "LowE"), (43, "LowE"), (46, "A"), (49, "A"), (52, "D"), (55, "G"), (58, "G"), (61, "B"),
                (64, "HighE"), (67, "HighE"), (70, "HighE"), (73, "HighE"), (76, "HighE"), (79, "HighE")]
# Meta's softest pick came out louder and duller than its medium one, so soft is the medium pick turned
# down 6 dB: the up-strums Tomisin chose in comparison guitar/05.
GUITAR_LAYERS = {"s": (2, -6.0), "m": (2, 0.0), "h": (3, 0.0)}
# How long a note rings (ADR 0362 D6): 8 s, its last 2 s dying away evenly in decibels, so a chord struck
# once a bar rings untouched to the next at 40 BPM. Kept to 4 s, Tomisin heard a chord at 60 BPM end
# slightly too soon; Meta's low strings are still sounding at 8 s, 30 dB down.
GUITAR_LONGEST, GUITAR_DIES_OVER = 8.0, 2.0
# Two more, for a note played alone above E5 (ADR 0381 D6): B-flat 5 and C6, the high E's 18th and 20th frets,
# with the brief's G5 at the 15th. Meta recorded the high E no higher than C6. Only the medium pick, the one a
# note alone is played with, and each keeps Meta's own ending: these recordings die away to silence by
# themselves, where the 2 s fade would start inside the 1.5 s a note this high rings (on C6, 0.41 s in).
GUITAR_ALONE = [(82, "HighE"), (84, "HighE")]


def in_tune(audio, cents_sharp):
    """Lower a note by `cents_sharp` (raise it, if negative) by playing it slower: its pitch and its length
    change together, by under 1 % here, so its tone is kept. Band-limited, through the spectrum, with
    silence added first so the end doesn't wrap round onto the start."""
    padded = np.concatenate([audio, np.zeros(int(0.05 * RATE))])
    stretch = 2 ** (cents_sharp / 1200)
    length = int(round(len(padded) * stretch))
    spectrum = np.fft.rfft(padded)
    resized = np.zeros(length // 2 + 1, dtype=complex)
    shared = min(len(spectrum), len(resized))
    resized[:shared] = spectrum[:shared]
    return (np.fft.irfft(resized, n=length) * (length / len(padded)))[:int(round(len(audio) * stretch))]


def piece_name(midi):
    """A guitar note's name in the brief, without its strength: `bb5`."""
    (brief, _), octave = note_name(midi)
    return f"{brief}{octave}"


def guitar(sources):
    """Meta's guitar runs sharp: its medium picks 0 to 12 cents, its hardest 1 to 6 more, as a hard pick
    pushes a string sharp. Heard against the player's tuned guitar or the drone, 19 cents beats about once
    a second on a low G, so every note is tuned to its name, read the way the audition reads it."""
    out = {}

    def cut(midi, string, level, dies_over, why):
        velocity, gain_db = GUITAR_LAYERS[level]
        (_, meta), octave = note_name(midi)
        relative = f"INSGuitarSteel_String{string}_Vel0{velocity}_{meta}{octave}_01.wav"
        audio = trim_start(sources.load("metaguitar", relative))
        sharp = cents_off(audio, midi)
        if sharp is not None:
            audio = in_tune(audio, sharp)
        audio = audio[:int(GUITAR_LONGEST * RATE)]
        if dies_over:
            audio = decay_out(audio, dies_over)
        tuned = "no clear pitch to tune" if sharp is None else f"tuned {-sharp:+.1f} cents"
        out[f"{piece_name(midi)}_{level}"] = (audio * 10 ** (gain_db / 20),
                                              [{"library": "metaguitar", "file": relative, "gain_db": gain_db,
                                                "tuned_cents": None if sharp is None else round(-sharp, 2)}],
                                              f"{string} string, recorded strength {velocity} of 3{why}; {tuned}")

    for midi, string in GUITAR_NOTES:
        for level in GUITAR_LAYERS:
            cut(midi, string, level, GUITAR_DIES_OVER, "")
    for midi, string in GUITAR_ALONE:
        cut(midi, string, "m", 0, ", for a note alone, with its own ending")
    return out


# ---------------------------------------------------------------- writing and checking

NAME_RULES = {   # the brief's forms, as SampleName reads them
    "drums": re.compile(r"^(kick|kick_jazz|snare|xstick|hat_closed|hat_open|hat_foot|ride|ride_bell|crash|clap"
                        r"|shaker|tom_high|tom_low)_[smh]_[1-9]$"),
    "keys": re.compile(r"^keys_([a-g](b|s)?[0-9])_[smh]$"),
    "guitar": re.compile(r"^[a-g](b|s)?[0-9]_[smh]$"),
}
EXPECTED = {"drums": 11 * 3 * 2 + 3 * 4 + 3 * 2 + 3 * 4,   # eleven pieces at 2 takes, the closed hat at 4, clap, shaker
            "keys": 17 * 3, "guitar": len(GUITAR_NOTES) * 3 + len(GUITAR_ALONE)}


def pcm16(audio):
    return np.clip(np.round(audio * 32767), -32768, 32767).astype("<i2")


def as_read(audio):
    """The samples as the phone reads the written file: rounded to 16 bits, which moves a quiet file's
    ending by a decibel or two."""
    return pcm16(audio).astype(np.float64) / 32768


def write_wav(path, audio):
    pcm = pcm16(audio)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(pcm.tobytes())


def starts_ms(audio):
    """When the sound starts as the audition reads it: the first sample within 24 dB of the peak."""
    return 1000 * int(np.argmax(np.abs(audio) >= np.max(np.abs(audio)) * 10 ** (-24 / 20))) / RATE


def check(sets):
    """Everything that would make a set unusable: a count, a name, a peak, a late start, an end that
    clicks, a note out of tune, or a sound whose soft, medium and hard don't get louder in that order.
    The audition flags each of these on the phone. Judging how they sound is left to the ear."""
    problems = []
    for group, files in sets.items():
        if len(files) != EXPECTED[group]:
            problems.append(f"{group}: {len(files)} files, expected {EXPECTED[group]}")
        for name, (audio, _, _) in files.items():
            if not NAME_RULES[group].match(name):
                problems.append(f"{group}/{name}: not a name the brief uses")
                continue
            audio = as_read(audio)
            if 20 * np.log10(np.max(np.abs(audio))) > CEILING_DB + 0.01:
                problems.append(f"{group}/{name}: peaks above {CEILING_DB} dBFS")
            late = starts_ms(audio)
            if late > 5:
                problems.append(f"{group}/{name}: starts {late:.1f} ms in")
            if tail_db(audio) > ABRUPT_TAIL_DB:
                problems.append(f"{group}/{name}: ends while still sounding ({tail_db(audio):.1f} dB)")
            if group in ("keys", "guitar"):
                cents = cents_off(audio, midi_of(name.split("_")[-2]))
                if cents is None:
                    problems.append(f"{group}/{name}: no clear pitch")
                elif abs(cents) > TUNING_TOLERANCE_CENTS:
                    problems.append(f"{group}/{name}: out of tune by {cents:+.1f} cents")
        pieces = {}
        for name, (audio, _, _) in files.items():
            piece, level = re.match(r"^(.*)_([smh])(?:_\d)?$", name).groups()
            pieces.setdefault(piece, {}).setdefault(level, []).append(hit_loudness(audio))
        alone = {piece_name(midi) for midi, _ in GUITAR_ALONE} if group == "guitar" else set()
        for piece, levels in pieces.items():
            have = "".join(level for level in "smh" if level in levels)
            if have != ("m" if piece in alone else "smh"):
                problems.append(f"{group}/{piece}: has the strengths '{have}', not "
                                + ("the medium pick alone" if piece in alone else "soft, medium and hard"))
                continue
            if piece in alone:
                continue
            loudness = [np.mean(levels[level]) for level in "smh"]
            if not loudness[0] < loudness[1] < loudness[2]:
                text = f"{group}/{piece}: soft, medium, hard at " + ", ".join(f"{v:.1f}" for v in loudness) + " LUFS"
                problems.append(text + " (not rising)")
    return problems


def main():
    root = os.path.abspath(os.path.expanduser(sys.argv[1] if len(sys.argv) > 1 else "~/Documents/redmoon-sound-sources"))
    out = os.path.abspath(os.path.expanduser(sys.argv[2] if len(sys.argv) > 2 else os.path.join(root, "cut")))
    if os.path.commonpath([out, REPO]) == REPO:
        sys.exit(f"{out} is inside the repo; these files are made from third-party recordings and stay out of it")
    if os.path.isdir(out) and os.listdir(out) and not os.path.exists(os.path.join(out, "provenance.json")):
        sys.exit(f"{out} has files and isn't an earlier cut; choose an empty folder")
    sources = Sources(root, os.path.join(root, ".decoded"))

    sets = {"drums": drums(sources), "keys": keys(sources), "guitar": guitar(sources)}
    for group, files in sets.items():   # one gain per set keeps its balance; its loudest file peaks at the ceiling
        loudest = max(np.max(np.abs(audio)) for audio, _, _ in files.values())
        gain = 10 ** (CEILING_DB / 20) / loudest
        sets[group] = {name: (audio * gain, parts, f"{note}; set gain {20 * np.log10(gain):+.2f} dB")
                       for name, (audio, parts, note) in files.items()}

    problems = check(sets)
    if problems:
        sys.exit("Not written:\n  " + "\n  ".join(problems))

    for group in sets:
        shutil.rmtree(os.path.join(out, group), ignore_errors=True)
        os.makedirs(os.path.join(out, group))
    records = []
    for group, files in sets.items():
        for name, (audio, parts, note) in sorted(files.items()):
            path = os.path.join(out, group, name + ".wav")
            write_wav(path, audio)
            with open(path, "rb") as f:
                digest = hashlib.sha256(f.read()).hexdigest()
            records.append({"file": f"{group}/{name}.wav", "sha256": digest, "seconds": round(len(audio) / RATE, 3),
                            "made_from": parts, "note": note})
    commit = subprocess.run(["git", "-C", REPO, "rev-parse", "--short", "HEAD"], capture_output=True, text=True)
    with open(os.path.join(out, "provenance.json"), "w") as f:
        json.dump({"made": date.today().isoformat(), "by": "scripts/cut-sounds.py (ADR 0357)",
                   "commit": commit.stdout.strip() or None,
                   "libraries": {key: {k: v for k, v in lib.items() if k != "folder"} for key, lib in LIBRARIES.items()},
                   "files": records}, f, indent=1)

    size = sum(os.path.getsize(os.path.join(out, r["file"])) for r in records)
    print(f"Wrote {len(records)} files to {out} ({size / 1e6:.1f} MB as WAV):")
    for group, files in sets.items():
        print(f"  {group}: {len(files)}")
    print("Not in these libraries, still to record: the four muted strums (mute_down_1, mute_down_2, mute_up_1, mute_up_2).")


if __name__ == "__main__":
    main()
