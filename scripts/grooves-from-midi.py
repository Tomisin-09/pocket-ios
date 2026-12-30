#!/usr/bin/env python3
"""Write the app's drum grooves from the producer's MIDI files (ADR 0390 D5).

Reads each `.mid` that `scripts/grooves.json` names, holds it to what the producer's brief says of it, and writes
`Pocket/Core/Audio/DrumGroove+Written.swift`: a row for each drum, a character a step, and the same again for the
groove's fill if it has one (ADR 0426). A file it can't take as written is refused with every reason, each by bar and
beat, and then nothing is written at all. The files stay out of this repository, which is public; the Swift names each
by its sha256.

Usage:
    python3 -I scripts/grooves-from-midi.py ~/Documents/redmoon-sound-sources/grooves   # write the tables
    python3 -I scripts/grooves-from-midi.py --show funk.mid                   # one file's rows; writes nothing
    python3 -I scripts/grooves-from-midi.py --check [folder]                  # are the tables in step?
"""
import argparse
import hashlib
import json
import pathlib
import re
import struct
import sys

REPO = pathlib.Path(__file__).resolve().parent.parent
MANIFEST = REPO / "scripts" / "grooves.json"
OUT = REPO / "Pocket" / "Core" / "Audio" / "DrumGroove+Written.swift"
HITS = REPO / "Pocket" / "Resources" / "Drums"

# The brief's General MIDI notes. A groove can name others in the manifest's "notes".
NOTES = {36: "kick", 37: "xstick", 38: "snare", 39: "clap", 42: "hat_closed", 44: "hat_foot", 45: "tom_low",
         46: "hat_open", 50: "tom_high", 51: "ride", 53: "ride_bell", 70: "shaker", 82: "shaker"}
# What General MIDI calls the notes most likely to turn up instead, for the refusal.
OTHERS = {35: "a second kick", 40: "a second snare", 41: "a low floor tom", 43: "a high floor tom",
          47: "a low-mid tom", 48: "a high-mid tom", 49: "a crash", 54: "a tambourine", 56: "a cowbell",
          57: "a second crash", 60: "a high bongo", 61: "a low bongo", 62: "a muted high conga",
          63: "an open high conga", 64: "a low conga", 69: "a cabasa", 75: "claves"}
# In the order the rows are written: the words a refusal uses, and the app's `DrumSound.Piece`.
PIECES = {"hat_closed": ("the closed hi-hat", "hatClosed"), "hat_open": ("the open hi-hat", "hatOpen"),
          "hat_foot": ("the hi-hat's foot", "hatFoot"), "ride": ("the ride", "ride"),
          "ride_bell": ("the ride's bell", "rideBell"), "shaker": ("the shaker", "shaker"),
          "clap": ("the clap", "clap"), "snare": ("the snare", "snare"), "xstick": ("the cross-stick", "crossStick"),
          "tom_high": ("the high tom", "tomHigh"), "tom_low": ("the low tom", "tomLow"),
          "kick": ("the kick", "kick"), "kick_jazz": ("the kick", "kickJazz")}
HATS = {"hat_closed", "hat_open", "hat_foot"}
PLACES = {(0, 1): "the beat", (1, 1): "the next beat", (1, 4): "the e", (1, 2): "the and", (3, 4): "the a",
          (1, 3): "the second triplet", (2, 3): "the third triplet", (1, 8): "the thirty-second after the beat",
          (3, 8): "the thirty-second before the and", (5, 8): "the thirty-second after the and",
          (7, 8): "the thirty-second before the next beat"}
SWINGS = ("straight", "light", "medium", "hard")
FAMILIES = ("rockAndFunk", "rnbAndHipHop", "africanAndLatin", "jazzAndBlues", "originals")   # DrumGroove.Family's
START = "extension DrumGroove {"


class Refused(Exception):
    """A file the converter won't take, with every reason."""

    def __init__(self, *reasons):
        super().__init__("\n".join(reasons))
        self.reasons = list(reasons)


# ---------------------------------------------------------------- reading a Standard MIDI File

def read_midi(data):
    """What the file says: ticks a quarter note, then [(tick, note, velocity)], [(tick, microseconds a quarter)],
    [(tick, (beats, note value))], the last note-off and the end of the longest track, in ticks."""
    at = 0

    def take(size):
        nonlocal at
        if at + size > len(data):
            raise Refused("the file is cut short: it ends in the middle of an event")
        at += size
        return data[at - size:at]

    def length():
        value = 0
        for _ in range(4):
            byte = take(1)[0]
            value = value << 7 | byte & 0x7F
            if byte < 0x80:
                return value
        raise Refused("the file has a length no MIDI file can have")

    if take(4) != b"MThd":
        raise Refused("this isn't a Standard MIDI File")
    header = take(struct.unpack(">I", take(4))[0])
    if len(header) < 6:
        raise Refused("this isn't a Standard MIDI File")
    kind, tracks, division = struct.unpack(">HHH", header[:6])
    if kind == 2:
        raise Refused("the file holds separate patterns (format 2): export the one groove")
    if division & 0x8000 or division == 0:
        raise Refused("the file is timed in film frames, not in beats: export it with a tempo and a meter")
    notes, tempos, meters, last_off, end = [], [], [], 0, 0
    while at < len(data):
        name, size = take(4), struct.unpack(">I", take(4))[0]
        stop = at + size
        if name != b"MTrk":
            take(size)
            continue
        tracks -= 1
        tick = status = 0
        while at < stop:
            tick += length()
            byte = take(1)[0]
            if byte == 0xFF:
                meta = take(1)[0]
                body = take(length())
                if meta == 0x2F:
                    break
                if meta == 0x51 and len(body) == 3 and any(body):
                    tempos.append((tick, int.from_bytes(body, "big")))
                if meta == 0x58 and len(body) >= 2:
                    meters.append((tick, (body[0], 2 ** body[1])))
            elif byte in (0xF0, 0xF7):
                take(length())
            else:
                if byte & 0x80:
                    status = byte
                    body = take(1 if status >> 4 in (0xC, 0xD) else 2)
                elif status:                      # running status: this byte is the event's first
                    body = bytes([byte]) + take(0 if status >> 4 in (0xC, 0xD) else 1)
                else:
                    raise Refused("the file has a note before anything says what it is")
                if status >> 4 == 9 and body[1]:
                    notes.append((tick, body[0], body[1]))
                elif status >> 4 in (8, 9):       # a note-on at velocity 0 is a note-off
                    last_off = max(last_off, tick)
        end = max(end, tick)
        at = max(at, stop)
    if tracks > 0:
        raise Refused("the file stops before its last track: copy it or export it again")
    return division, sorted(notes), sorted(tempos), sorted(meters), last_off, end


# ---------------------------------------------------------------- holding it to the brief

def convert(entry, data):
    """One file's (rows, bars), where a row is (piece, steps a beat, chart), or `Refused` with every reason."""
    division, notes, tempos, meters, last_off, end = read_midi(data)
    beats, value = (int(part) for part in entry["meter"].split("/"))
    said = {meter for _, meter in meters} or {(4, 4)}
    if said != {(beats, value)}:
        words = " and ".join(f"{top}/{bottom}" for top, bottom in sorted(said))
        silent = "" if meters else " (it names no meter, which a MIDI file means as 4/4)"
        raise Refused(f"the file is in {words}{silent}, and should be in {entry['meter']}")
    if not notes:
        raise Refused("there isn't a drum note in the file")
    if division < 48 or division % 4:
        raise Refused(f"{division} ticks to a quarter note are too few to write its notes exactly: use 480")
    beat = division * 4 // value
    bar = beat * beats

    def where(tick):
        return f"bar {tick // bar + 1}, beat {tick % bar // beat + 1}"

    bars = notes[-1][0] // bar + 1
    reasons = tempo_reasons(entry, tempos) + length_reasons(notes, bar, bars, last_off, end, where)
    names = {**NOTES, **{int(note): piece for note, piece in entry.get("notes", {}).items()}}
    # Thirty-seconds only where the manifest expects them: hard swing played in by hand can land on one exactly.
    steps = ((1, 2, 4, 3) if value == 4 else (1, 2)) + ((8,) if entry.get("finest") == 8 else ())
    hits, strayed, played = {}, [], {}
    for tick, note, velocity in notes:
        piece = names.get(note)
        if piece is None:
            known = f" ({OTHERS[note]} in General MIDI)" if note in OTHERS else ""
            reasons.append(f"{where(tick)}: note {note}{known} isn't a drum this groove can play")
            continue
        piece = entry["kick"] if piece == "kick" else piece
        drum, into = PIECES[piece][0], tick % beat
        place = spot(into, beat, steps)
        if place is None:
            near = min(((step, per) for per in steps for step in range(per + 1)),
                       key=lambda pair: abs(into - pair[0] * beat / pair[1]))
            late = into - near[0] * beat / near[1]
            near = (near[0] // near[1], 1) if near[0] % near[1] == 0 else near
            name = "the sixteenth" if value == 8 and near[1] == 2 else PLACES[near]
            reasons.append(f"{where(tick)}: {drum} is {abs(late):.4g} ticks {'after' if late > 0 else 'before'} "
                           f"{name}, at {division} to a quarter note")
            strayed.append(into / beat)
            continue
        together = hits.setdefault((tick // bar, tick % bar // beat, place), {})
        strength = "s" if velocity < 60 else "m" if velocity < 98 else "h"
        played.setdefault((piece, strength), {}).setdefault(velocity, tick)
        if piece in together:
            reasons.append(f"{where(tick)}: {drum} is there twice")
        elif piece in HATS and HATS & set(together):
            reasons.append(f"{where(tick)}: two sounds of the one hi-hat at once")
        else:
            together[piece] = strength
    reasons += swung_reasons(strayed) + loudness_reasons(played, where)
    if reasons:
        raise Refused(*reasons)
    first, second = ({key[1:]: hit for key, hit in hits.items() if key[0] == number} for number in (0, 1))
    if first == second:                           # the same bar twice is one bar
        hits, bars = {(0, *key): hit for key, hit in first.items()}, 1
    return rows_of(hits, beats, bars), bars


def spot(into, beat, steps):
    """The place `into` ticks through a beat of `beat`, as (step, steps a beat), or `None` off the grid. Exact, but
    for a triplet in a file whose beat doesn't divide by three, which could only be rounded."""
    for per in steps:
        for step in range(per):
            exact = step * beat / per
            if into == exact or (beat % per and abs(into - exact) < 1):
                return (0, 1) if step == 0 else (step, per)
    return None


def tempo_reasons(entry, tempos):
    """A MIDI file counts quarter notes a minute; the brief counts dotted quarters in 12/8 and 6/8."""
    quarters = sorted({60e6 / micros for _, micros in tempos})
    if not quarters:
        return ["the file names no tempo"]
    if len(quarters) > 1:
        return [f"the tempo changes, from {quarters[0]:.4g} to {quarters[-1]:.4g}"]
    beats, value = (int(part) for part in entry["meter"].split("/"))
    dotted = value == 8 and beats % 3 == 0
    low, high = entry["bpm"]
    said = quarters[0]
    if low - 0.5 <= said / (1.5 if dotted else 1) <= high + 0.5:
        return []
    counted = f", which is {said / 1.5:.4g} dotted quarters" if dotted else ""
    meant = f". If {said:.4g} is the dotted-quarter tempo, the file should say {said * 1.5:.4g}" \
        if dotted and low <= said <= high else ""
    return [f"the tempo is {said:.4g} quarter notes a minute{counted}, and should be {low} to {high}{meant}"]


def length_reasons(notes, bar, bars, last_off, end, where):
    """One or two bars, looping from beat 1, with nothing left over."""
    ticks = [tick for tick, _, _ in notes]
    if bars > 2:
        over = [tick for tick in ticks if tick >= 2 * bar]
        left_in = ". That is the loop's next downbeat: leave it out" if set(over) == {2 * bar} else ""
        return [f"{where(over[0])}: the groove goes on past two bars{left_in}"]
    if ticks[0] >= bar:
        return ["bar 1 is empty"]
    if bars == 2 and max(ticks) == bar:
        return ["bar 2 has only its first beat, as when a one-bar loop's next downbeat is left in: leave it out, or "
                "send both bars"]
    if end > bars * bar and end > last_off:
        return [f"the file runs on to {where(end - 1)}, and nothing plays after bar {bars}"]
    return []


def swung_reasons(strayed):
    """A hint, when every note off the grid is late by the same share of its pair: the file is swung already."""
    for name, pair in (("eighths", 1.0), ("sixteenths", 0.5)):
        shares = [round(part % pair / pair, 2) for part in strayed]
        if shares and min(shares) > 0.5 and max(shares) < 0.72 and max(shares) - min(shares) <= 0.02:
            return [f"each of those falls {shares[0]:.0%} of the way through its pair of {name}, so the file is swung "
                    "already: ask for it straight, with light, medium or hard written beside it"]
    return []


def loudness_reasons(played, where):
    """Three loudnesses a drum, one velocity for each, so that none is guessed at."""
    words = {"s": "soft (1 to 59)", "m": "medium (60 to 97)", "h": "hard (98 to 127)"}
    return [f"{PIECES[piece][0]} is played at "
            + " and ".join(f"{velocity} ({where(tick)})" for velocity, tick in sorted(found.items()))
            + f", which all read as {words[strength]}: use one velocity for each loudness, such as 40, 80 and 115"
            for (piece, strength), found in played.items() if len(found) > 1]


def rows_of(hits, beats, bars):
    """[(piece, steps a beat, chart)]: a row for each drum, and a second where it plays triplets beside other notes."""
    rows = []
    for piece in PIECES:
        mine = {key: hit[piece] for key, hit in hits.items() if piece in hit}
        thirds = any(place[1] == 3 for _, _, place in mine)
        finest = max((place[1] for _, _, place in mine if place[1] != 3), default=1)
        wanted = [(3, {1, 3})] if thirds and finest == 1 else [(finest, {1, 2, 4, 8})] + [(3, {3})] * thirds
        for per, places in wanted if mine else []:
            chart = [[["-"] * per for _ in range(beats)] for _ in range(bars)]
            for (bar, beat, place), strength in mine.items():
                if place[1] in places:
                    chart[bar][beat][place[0] * per // place[1]] = strength
            rows.append((piece, per, " | ".join(" ".join("".join(beat) for beat in bar) for bar in chart)))
    return rows


def sounds(rows):
    """The sounds a groove's rows play, by the cut's names."""
    return {f"{piece}_{mark}" for piece, _, chart in rows for mark in chart if mark in "smh"}


# ---------------------------------------------------------------- the app's Swift

def sha256(data):
    return hashlib.sha256(data).hexdigest()


def lanes(rows):
    """Those rows as the app's `DrumLane`s."""
    return ",\n".join(f'            DrumLane(.{PIECES[piece][1]}, per: {per}, "{chart}")' for piece, per, chart in rows)


def tables(grooves, called="written"):
    """The Swift the app compiles: `grooves` is what `convert_all` gives, in the manifest's order."""
    out, names = [START, ""], []
    for entry, rows, bars, fill in grooves:
        if rows is None:                          # written by hand in DrumGroove.swift: only its place is said
            names.append(entry["by_hand"])
            continue
        names.append(called + "".join(word.capitalize() for word in entry["name"].split("_")))
        name, title, detail = (json.dumps(entry[key], ensure_ascii=False) for key in ("name", "title", "detail"))
        filled = f" Its fill is {entry['fill']}." if fill else ""
        out += [f"    /// {entry['file']}: {'one bar' if bars == 1 else 'two bars'} of {entry['meter']}.{filled}",
                f"    private static let {names[-1]} = DrumGroove(",
                f"        id: Name({name}), title: {title},",
                f"        detail: {detail},",
                f"        beatsPerBar: {entry['meter'].split('/')[0]},",
                "        hits: DrumLane.hits([", lanes(rows), "        ]),",
                f"        trimDecibels: {entry['trim']:g}, bars: {bars}, swing: .{entry['swing']},",
                f"        tempo: {entry['tempo']}, family: .{entry['family']}, "
                f"feel: {json.dumps(entry['feel'], ensure_ascii=False)}" + ("," if fill else ")")]
        out += ["        fill: DrumLane.hits([", lanes(fill), "        ]))"] if fill else []
        out.append("")
    listed = "\n        " + ",\n        ".join(names) + "\n    " if names else ""
    out += [f"    static let {called}: [DrumGroove] = [{listed}]", "}", ""]
    return "\n".join(out)


def files_of(entry):
    """The files a groove is made from: its own, and its fill's. None for one written by hand."""
    return [entry[key] for key in ("file", "fill") if entry.get(key)]


def look_reasons(entry):
    """What `scripts/grooves.json` has to say of a groove itself, for the Groove page and how it's played (ADR 0430)."""
    found = []
    if not entry.get("detail"):
        found.append("its detail in scripts/grooves.json is empty: a line saying what it plays")
    if not entry.get("feel"):
        found.append("its feel in scripts/grooves.json is empty: a few words on how it feels")
    if entry.get("family") not in FAMILIES:
        found.append(f"its family in scripts/grooves.json is one of {', '.join(FAMILIES)}")
    if entry.get("swing") not in SWINGS:
        found.append("its swing in scripts/grooves.json is the producer's word: straight, light, medium or hard")
    beats, value = (int(part) for part in entry["meter"].split("/"))
    eighths = 3 if value == 8 and beats % 3 == 0 else 1        # the brief counts dotted quarters, the metronome eighths
    low, high = (each * eighths for each in entry["bpm"])
    tempo = entry.get("tempo")
    if not isinstance(tempo, int) or not low <= tempo <= high:
        found.append(f"its tempo in scripts/grooves.json is a whole number from {low} to {high}, "
                     f"{'eighths' if eighths == 3 else 'beats'} a minute as the metronome counts {entry['meter']}")
    return found


def convert_fill(entry, files):
    """The rows of a groove's fill (ADR 0426): one bar, on the groove's drums and held to the same brief."""
    if entry["fill"] not in files:
        raise Refused(f"it's the fill of {entry['file']}, and it isn't in this folder")
    rows, bars = convert(entry, files[entry["fill"]])
    if bars != 1:
        raise Refused("a fill is one bar, and this is two")
    return rows


def convert_all(manifest, files):
    """[(entry, rows, bars, fill)] for every groove there is, in the manifest's order, or `Refused` with every reason.
    `fill` is its fill's rows, or `None`; the rows of one written by hand are `None` too."""
    entries = json.loads(manifest)["grooves"]
    known = [name for entry in entries for name in files_of(entry)]
    reasons = [f"{name}: scripts/grooves.json has no groove with this file. It has {', '.join(known)}"
               for name in sorted(set(files) - set(known))]
    done = []
    for entry in entries:
        if entry.get("by_hand"):
            done.append((entry, None, 1, None))
            continue
        if entry["file"] not in files:
            continue
        found = look_reasons(entry)
        rows, bars, fill = [], 1, None
        try:
            rows, bars = convert(entry, files[entry["file"]])
        except Refused as refused:
            found += refused.reasons
        reasons += [f"{entry['file']}: {reason}" for reason in found]
        try:
            fill = convert_fill(entry, files) if entry.get("fill") else None
        except Refused as refused:
            reasons += [f"{entry['fill']}: {reason}" for reason in refused.reasons]
        done.append((entry, rows, bars, fill))
    if reasons:
        raise Refused(*reasons)
    return done


def swift_file(manifest, files):
    """The whole of `DrumGroove+Written.swift`: what it was made from, by sha256, then the tables."""
    body = tables(convert_all(manifest, files))
    sums = [("grooves.json", sha256(manifest)), ("the tables below", sha256(body.encode()))]
    sums += [(name, sha256(files[name])) for name in sorted(files)]
    head = ["import Foundation", "",
            "// Written by scripts/grooves-from-midi.py (ADR 0390 D5) from scripts/grooves.json and the producer's MIDI",
            "// files, which aren't in this repository. Don't edit it: change those and run the script again. CI",
            "// compares the first two sums; `--check <folder>` compares everything.",
            *(f"//   {digest}  {name}" for name, digest in sums), "", ""]
    return "\n".join(head) + body


def stale(text, manifest, files=None):
    """Why the committed Swift is out of step, a line each: none if it isn't. Without the producer's files, the two
    things that can be seen without them: a hand edit, and a manifest changed since."""
    if files is not None:
        return [] if text == swift_file(manifest, files) else \
            ["DrumGroove+Written.swift isn't what these files and scripts/grooves.json make: run the script again"]
    sums = {name: digest for digest, name in re.findall(r"^//   ([0-9a-f]{64})  (.+)$", text, re.MULTILINE)}
    head, found, rest = text.partition(START)
    added = [line for line in head.splitlines() if line and not line.startswith("//") and line != "import Foundation"]
    reasons = []
    if added or sums.get("the tables below") != sha256((found + rest).encode()):
        reasons.append("DrumGroove+Written.swift was edited by hand: change the producer's file or "
                       "scripts/grooves.json, and run scripts/grooves-from-midi.py")
    if sums.get("grooves.json") != sha256(manifest):
        reasons.append("scripts/grooves.json has changed since the tables were written: run "
                       "scripts/grooves-from-midi.py again")
    return reasons


def dropped(text, manifest, files):
    """The files the tables were written from before, still in the manifest, that aren't in the folder now: a wrong
    folder would otherwise take grooves out of the app without a word."""
    named = {name for entry in json.loads(manifest)["grooves"] for name in files_of(entry)}
    before = re.findall(r"^//   [0-9a-f]{64}  (.+\.midi?)$", text, re.MULTILINE)
    return [f"{name}: its groove was written before, and the file isn't in this folder now: put it back, or take the "
            "groove out of scripts/grooves.json" for name in before if name in named and name not in files]


# ---------------------------------------------------------------- the command

def midi_files(folder):
    return {path.name: path.read_bytes() for path in sorted(folder.expanduser().iterdir())
            if path.suffix.lower() in (".mid", ".midi")}


def show(path, manifest):
    entry = next((one for one in json.loads(manifest)["grooves"] if path.name in files_of(one)), None)
    if entry is None:
        raise Refused(f"{path.name}: scripts/grooves.json has no groove with this file")
    rows, bars = convert(entry, path.expanduser().read_bytes())
    title = entry["title"] + (", its fill" if path.name == entry.get("fill") else "")
    print(f"{title}: {'one bar' if bars == 1 else 'two bars'} of {entry['meter']}")
    for piece, _, chart in rows:
        print(f"  {piece:10}  {chart}")


def check(folder, manifest):
    text = OUT.read_text()
    reasons = stale(text, manifest, midi_files(folder) if folder else None)
    if reasons:
        raise Refused(*reasons)
    count = len(re.findall(r"^    private static let ", text, re.MULTILINE))
    against = "the producer's files" if folder else "scripts/grooves.json"
    print(f"grooves: {count} written, in step with {against}")


def write(folder, manifest):
    files = midi_files(folder)
    missing = dropped(OUT.read_text(), manifest, files) if OUT.exists() else []
    if missing:
        raise Refused(*missing)
    OUT.write_text(swift_file(manifest, files))
    made = [one for one in convert_all(manifest, files) if one[1] is not None]
    print(f"grooves: {len(made)} written, {sum(fill is not None for *_, fill in made)} with a fill, in "
          f"{OUT.relative_to(REPO)}")
    needed = {sound for _, rows, _, fill in made for sound in sounds(rows + (fill or []))}
    silent = sorted(sound for sound in needed if not (HITS / f"drum_{sound}_1.caf").exists())
    if silent:
        print(f"The app has no recording of {', '.join(silent)}: add them to SOUNDS in scripts/encode-drums.py and "
              "run it, or no drum plays at all.")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("folder", nargs="?", type=pathlib.Path, help="the producer's .mid files")
    parser.add_argument("--check", action="store_true", help="write nothing: are the tables in step?")
    parser.add_argument("--show", type=pathlib.Path, metavar="FILE", help="write nothing: one file's rows")
    said = parser.parse_args()
    try:
        manifest = MANIFEST.read_bytes()
        if said.show:
            show(said.show, manifest)
        elif said.check:
            check(said.folder, manifest)
        elif said.folder:
            write(said.folder, manifest)
        else:
            parser.error("give the folder of MIDI files, --show or --check")
    except Refused as refused:
        sys.exit("\n".join(refused.reasons))
    except OSError as error:
        sys.exit(f"{error.filename}: {error.strerror}")


if __name__ == "__main__":
    main()
