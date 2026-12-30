#!/usr/bin/env python3
"""Tests for `grooves-from-midi.py` (ADR 0390 D5). Every MIDI file here is built in memory, so none of the
producer's is needed.

Usage:
    python3 -I scripts/test_grooves_from_midi.py                  # run them, as CI and the pre-push hook do
    python3 -I scripts/test_grooves_from_midi.py --write-sample   # rewrite the Swift the app's tests compile
"""
import importlib.util
import json
import pathlib
import struct
import sys
import unittest

sys.dont_write_bytecode = True
HERE = pathlib.Path(__file__).resolve().parent
SAMPLE_FILE = HERE.parent / "PocketTests" / "DrumGroove+Sample.swift"
SPEC = importlib.util.spec_from_file_location("grooves", HERE / "grooves-from-midi.py")
grooves = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(grooves)
convert, dropped, stale, swift_file, Refused = (
    grooves.convert, grooves.dropped, grooves.stale, grooves.swift_file, grooves.Refused)

HARD, MEDIUM, SOFT = 115, 80, 40


def midi(notes, meter=(4, 4), bpm=120.0, division=480, end=None, kind=1, running=False, chunk=b"",
         split=False):
    """A Standard MIDI File's bytes. `notes` is [(tick, note, velocity)]; `meter` or `bpm` `None` leaves it out, and
    `split` gives each drum a track of its own."""
    def length(number):
        out = bytearray([number & 0x7F])
        while number := number >> 7:
            out.insert(0, number & 0x7F | 0x80)
        return bytes(out)

    def track(events, last):
        body, at, status = b"", 0, None
        for tick, event in sorted(events, key=lambda pair: pair[0]):
            again = running and event[0] == status and event[0] < 0xF0
            body += length(tick - at) + (event[1:] if again else event)
            at, status = tick, event[0]
        body += length(max(0, last - at)) + b"\xff\x2f\x00"
        return b"MTrk" + struct.pack(">I", len(body)) + body

    top, bottom = meter or (4, 4)
    conductor = [(0, b"\xff\x58\x04" + bytes([top, {4: 2, 8: 3}[bottom], 24, 8]))] if meter else []
    if bpm:
        conductor.append((0, b"\xff\x51\x03" + round(60e6 / bpm).to_bytes(3, "big")))
    played = [(tick, bytes([0x99, note, velocity])) for tick, note, velocity in notes]
    played += [(tick + 30, bytes([0x99, note, 0])) for tick, note, _ in notes]
    bar = division * 4 // bottom * top
    last = end or (max((tick for tick, _, _ in notes), default=0) // bar + 1) * bar
    drums = [[each for each in played if each[1][1] == note] for note in sorted({note for _, note, _ in notes})]
    tracks = [track(conductor, 0)] + [track(each, last) for each in (drums if split else [played])] if kind else [
        track(conductor + played, last)]
    return b"MThd" + struct.pack(">IHHH", 6, kind, len(tracks), division) + chunk + b"".join(tracks)


def rock(ticks=480):
    """`DrumGroove.plainRock`, the app's tests' plain beat, hit for hit."""
    out = [(beat * ticks + half, 42, SOFT if half else MEDIUM) for beat in range(4) for half in (0, ticks // 2)]
    out += [(0, 36, HARD), (2 * ticks, 36, MEDIUM), (2 * ticks + ticks // 2, 36, MEDIUM)]
    return out + [(ticks, 38, HARD), (3 * ticks, 38, HARD)]


def jazz(ticks=480):
    """`DrumGroove.jazz`, hit for hit."""
    skip = round(ticks * 2 / 3)
    out = [(0, 51, MEDIUM), (ticks, 51, HARD), (ticks + skip, 51, SOFT), (2 * ticks, 51, MEDIUM),
           (3 * ticks, 51, HARD), (3 * ticks + skip, 51, SOFT)]
    out += [(ticks, 44, MEDIUM), (3 * ticks, 44, MEDIUM), (3 * ticks, 37, MEDIUM)]
    return out + [(beat * ticks, 36, SOFT) for beat in range(4)]


def blues():
    """A 12/8 bar: every eighth, with the kick on 1 and 7 and the snare on 4 and 10."""
    out = [(beat * 240, 42, SOFT if beat % 3 else MEDIUM) for beat in range(12)]
    return out + [(0, 36, HARD), (720, 38, HARD), (1440, 36, HARD), (2160, 38, HARD)]


def two_bars():
    """Sixteenths, a clap and a shaker over two bars that differ."""
    out = [(step * 120, 82, SOFT if step % 4 else MEDIUM) for step in range(32)]
    return out + [(480, 39, HARD), (1440, 39, HARD), (2400, 39, HARD), (3240, 39, SOFT), (0, 36, HARD),
                  (360, 36, MEDIUM), (1920, 36, HARD), (2760, 36, MEDIUM)]


def doubles():
    """Quick pairs on the kick, a thirty-second apart, on both sides of the beat and of the *and*."""
    out = [(beat * 480, 42, MEDIUM) for beat in range(4)] + [(480, 38, HARD), (1440, 38, HARD), (0, 36, MEDIUM)]
    return out + [(60, 36, SOFT), (1140, 36, SOFT), (1200, 36, MEDIUM), (1260, 36, SOFT), (1860, 36, SOFT)]


def fill():
    """A bar round the toms."""
    return [(0, 38, HARD), (240, 38, MEDIUM), (480, 50, HARD), (720, 50, MEDIUM), (960, 45, HARD), (1320, 45, MEDIUM),
            (1440, 36, MEDIUM)]


def entry(name, meter="4/4", bpm=(70, 140), kick="kick", swing="straight", **more):
    tempo = sum(bpm) // 2 * (3 if meter in ("6/8", "12/8") else 1)
    return {"file": f"{name}.mid", "name": name, "title": name.replace("_", " ").capitalize(), "detail": "A test",
            "meter": meter, "bpm": list(bpm), "kick": kick, "swing": swing, "trim": 0, "family": "rockAndFunk",
            "feel": "Like a test", "tempo": tempo, **more}


ROCK, BLUES = entry("rock"), entry("slow_blues", "12/8", (45, 70))
JAZZ = entry("jazz", bpm=(100, 240), kick="kick_jazz")
QUICK = entry("quick", swing="hard", finest=8, fill="quick_fill.mid")
ROCK_ROWS = [("hat_closed", 2, "ms ms ms ms"), ("snare", 1, "- h - h"), ("kick", 2, "h- -- mm --")]
JAZZ_ROWS = [("hat_foot", 1, "- m - m"), ("ride", 3, "m-- h-s m-- h-s"), ("xstick", 1, "- - - m"),
             ("kick_jazz", 1, "s s s s")]
SAMPLE = [(ROCK, midi(rock())), (JAZZ, midi(jazz())), (BLUES, midi(blues(), (12, 8), 90)),
          (entry("afrobeats", bpm=(95, 110), swing="light"), midi(two_bars(), bpm=103)), (QUICK, midi(doubles()))]
FILES = {**{one["file"]: data for one, data in SAMPLE}, "quick_fill.mid": midi(fill())}


def listing(*entries):
    """A manifest of these entries, as `scripts/grooves.json` is read."""
    return json.dumps({"grooves": entries}).encode()


MANIFEST = listing(*(one for one, _ in SAMPLE))


def sample_swift():
    """The Swift the app's own tests compile and play: these five grooves, as the converter writes them."""
    head = ["import Foundation", "@testable import Pocket", "",
            "// Written by `python3 -I scripts/test_grooves_from_midi.py --write-sample` (ADR 0390 D5): what the",
            "// converter makes of that file's five grooves, so the Swift it writes is compiled and played.", "", ""]
    return "\n".join(head) + grooves.tables(grooves.convert_all(MANIFEST, FILES), "sample")


class Reading(unittest.TestCase):
    """Every way a program may write the same bar."""

    def test_rock_and_jazz_come_back_as_the_app_has_them(self):
        self.assertEqual(convert(ROCK, midi(rock())), (ROCK_ROWS, 1))
        self.assertEqual(convert(JAZZ, midi(jazz())), (JAZZ_ROWS, 1))

    def test_one_track_or_two_running_status_or_an_unknown_chunk(self):
        for kind in (0, 1):
            for running in (False, True):
                self.assertEqual(convert(ROCK, midi(rock(), kind=kind, running=running)), (ROCK_ROWS, 1))
        self.assertEqual(convert(ROCK, midi(rock(), chunk=b"XFIH\0\0\0\3abc")), (ROCK_ROWS, 1))

    def test_no_meter_is_four_four_and_the_track_may_end_early(self):
        self.assertEqual(convert(ROCK, midi(rock(), meter=None)), (ROCK_ROWS, 1))
        self.assertEqual(convert(ROCK, midi(rock(), end=1710)), (ROCK_ROWS, 1))

    def test_a_triplet_in_a_file_that_can_only_round_it(self):
        for ticks in (96, 100, 480, 960, 1000):
            self.assertEqual(convert(JAZZ, midi(jazz(ticks), division=ticks)), (JAZZ_ROWS, 1), ticks)

    def test_a_file_cut_short_anywhere_is_refused(self):
        whole = midi(rock())
        for size in range(len(whole) - 1):
            with self.assertRaises(Refused, msg=size):
                convert(ROCK, whole[:size])

    def test_a_file_that_lost_its_last_track_is_refused(self):
        whole = midi(rock(), split=True)
        self.assertEqual(convert(ROCK, whole), (ROCK_ROWS, 1))
        with self.assertRaisesRegex(Refused, "stops before its last track"):
            convert(ROCK, whole[:whole.rindex(b"MTrk")])


class Shapes(unittest.TestCase):

    def test_two_bars_that_differ_and_two_that_dont(self):
        again = [(tick + 1920, note, velocity) for tick, note, velocity in rock()]
        self.assertEqual(convert(ROCK, midi(rock() + again)), (ROCK_ROWS, 1))
        rows, bars = convert(ROCK, midi(rock() + again + [(2280, 36, SOFT)]))
        self.assertEqual(bars, 2)
        self.assertEqual(rows[-1], ("kick", 4, "h--- ---- m-m- ---- | h--s ---- m-m- ----"))

    def test_twelve_eight_counts_eighths_and_takes_a_sixteenth(self):
        file = midi(blues(), (12, 8), 90)
        self.assertEqual(convert(BLUES, file), ([("hat_closed", 1, "m s s m s s m s s m s s"),
                                                 ("snare", 1, "- - - h - - - - - h - -"),
                                                 ("kick", 1, "h - - - - - h - - - - -")], 1))
        rows, _ = convert(BLUES, midi(blues() + [(600, 38, SOFT)], (12, 8), 90))
        self.assertIn(("snare", 2, "-- -- -s h- -- -- -- -- -- h- -- --"), rows)

    def test_triplets_beside_sixteenths_take_a_row_of_their_own(self):
        rows, _ = convert(ROCK, midi(rock() + [(1600, 38, SOFT), (120, 38, SOFT)]))
        self.assertEqual([row for row in rows if row[0] == "snare"],
                         [("snare", 4, "-s-- h--- ---- h---"), ("snare", 3, "--- --- --- -s-")])

    def test_a_note_the_manifest_names(self):
        rows, _ = convert(entry("rock", notes={"64": "clap"}), midi(rock() + [(480, 64, HARD)]))
        self.assertIn(("clap", 1, "- h - -"), rows)

    def test_thirty_seconds_only_where_the_manifest_expects_them(self):
        rows, _ = convert(QUICK, midi(doubles()))
        self.assertEqual([row for row in rows if row[1] == 8],
                         [("kick", 8, "ms------ -------- ---sms-- -------s")])
        with self.assertRaises(Refused) as caught:
            convert(ROCK, midi(doubles()))
        self.assertEqual(len(caught.exception.reasons), 4, "the four, and not the one on the and of 3")

    def test_the_toms(self):
        rows, _ = convert(ROCK, FILES["quick_fill.mid"])
        self.assertEqual(rows, [("snare", 2, "hm -- -- --"), ("tom_high", 2, "-- hm -- --"),
                                ("tom_low", 4, "---- ---- h--m ----"), ("kick", 1, "- - - m")])


class Refusing(unittest.TestCase):
    """Each names the bar and the beat, and says what to do."""

    def reasons(self, data, groove=ROCK):
        with self.assertRaises(Refused) as caught:
            convert(groove, data)
        return caught.exception.reasons

    def test_off_the_grid(self):
        self.assertEqual(self.reasons(midi(rock() + [(494, 37, HARD)])),
                         ["bar 1, beat 2: the cross-stick is 14 ticks after the beat, at 480 to a quarter note"])
        self.assertEqual(self.reasons(midi(rock() + [(955, 37, HARD)])),
                         ["bar 1, beat 2: the cross-stick is 5 ticks before the next beat, at 480 to a quarter note"])

    def test_swung_already(self):
        light = [(0, 42, 80), (264, 42, 80), (480, 42, 80), (744, 42, 80)]
        self.assertIn("55% of the way through its pair of eighths", self.reasons(midi(light))[-1])
        medium = rock() + [(step * 240 + 144, 37, SOFT) for step in range(8)]
        self.assertIn("60% of the way through its pair of sixteenths", self.reasons(midi(medium))[-1])

    def test_a_drum_it_cant_play(self):
        self.assertEqual(self.reasons(midi(rock() + [(480, 64, 80), (960, 20, 80)])),
                         ["bar 1, beat 2: note 64 (a low conga in General MIDI) isn't a drum this groove can play",
                          "bar 1, beat 3: note 20 isn't a drum this groove can play"])

    def test_twice_and_two_hats_at_once(self):
        self.assertEqual(self.reasons(midi(rock() + [(480, 38, HARD), (960, 46, HARD)])),
                         ["bar 1, beat 2: the snare is there twice",
                          "bar 1, beat 3: two sounds of the one hi-hat at once"])

    def test_the_wrong_length(self):
        self.assertEqual(self.reasons(midi(rock() + [(2400, 38, HARD), (4320, 38, HARD)])),
                         ["bar 3, beat 2: the groove goes on past two bars"])
        left_in = midi(rock() + [(2400, 38, HARD), (3840, 36, HARD)])
        self.assertIn("the loop's next downbeat", self.reasons(left_in)[0])
        self.assertIn("bar 2 has only its first beat", self.reasons(midi(rock() + [(1920, 36, HARD)]))[0])
        self.assertEqual(self.reasons(midi([(tick + 1920, note, loud) for tick, note, loud in rock()])),
                         ["bar 1 is empty"])
        self.assertEqual(self.reasons(midi(rock(), end=7680)),
                         ["the file runs on to bar 4, beat 4, and nothing plays after bar 1"])

    def test_the_wrong_tempo(self):
        self.assertEqual(self.reasons(midi(rock(), bpm=200)),
                         ["the tempo is 200 quarter notes a minute, and should be 70 to 140"])
        self.assertEqual(self.reasons(midi(rock(), bpm=None)), ["the file names no tempo"])
        self.assertEqual(self.reasons(midi(blues(), (12, 8), 60), BLUES),
                         ["the tempo is 60 quarter notes a minute, which is 40 dotted quarters, and should be 45 to 70. "
                          "If 60 is the dotted-quarter tempo, the file should say 90"])

    def test_the_wrong_meter(self):
        self.assertEqual(self.reasons(midi(rock(), bpm=90), BLUES), ["the file is in 4/4, and should be in 12/8"])
        self.assertIn("it names no meter", self.reasons(midi(blues(), None, 90), BLUES)[0])

    def test_loudness_that_would_be_guessed_at(self):
        self.assertEqual(self.reasons(midi(rock() + [(120, 42, 62)])),
                         ["the closed hi-hat is played at 62 (bar 1, beat 1) and 80 (bar 1, beat 1), which all read as "
                          "medium (60 to 97): use one velocity for each loudness, such as 40, 80 and 115"])

    def test_not_a_file_it_can_read(self):
        whole = midi(rock())
        for data, said in ((b"RIFF" + whole, "isn't a Standard MIDI File"),
                           (whole[:9] + b"\2" + whole[10:], "format 2"),
                           (whole[:12] + b"\xe7\x28" + whole[14:], "film frames"),
                           (midi([]), "isn't a drum note"),
                           (midi([(0, 36, 100)], division=24), "too few")):
            self.assertIn(said, self.reasons(data)[0])

    def test_every_reason_at_once(self):
        self.assertEqual(len(self.reasons(midi(rock() + [(494, 37, HARD), (480, 64, 80)], bpm=200))), 3)


class Writing(unittest.TestCase):

    def setUp(self):
        self.manifest, self.files = MANIFEST, dict(FILES)

    def test_in_step_until_something_moves(self):
        text = swift_file(self.manifest, self.files)
        self.assertEqual(stale(text, self.manifest), [])
        self.assertEqual(stale(text, self.manifest, self.files), [])
        self.assertIn("edited by hand", stale(text.replace('"- h - h"', '"- m - h"'), self.manifest)[0])
        slipped_in = text.replace("extension DrumGroove {", "let more = 1\n\nextension DrumGroove {")
        self.assertIn("edited by hand", stale(slipped_in, self.manifest)[0])
        self.assertIn("grooves.json has changed", stale(text, self.manifest + b" ")[0])
        self.assertEqual(len(stale("", self.manifest)), 2)
        moved = {**self.files, "rock.mid": midi(rock() + [(1560, 36, SOFT)])}
        self.assertEqual(len(stale(text, self.manifest, moved)), 1)

    def test_none_yet(self):
        text = swift_file(self.manifest, {})
        self.assertIn("static let written: [DrumGroove] = []", text)
        self.assertEqual(stale(text, self.manifest), [])
        self.assertEqual(dropped(text, self.manifest, {}), [])

    def test_a_wrong_folder_cant_take_a_groove_out(self):
        text = swift_file(self.manifest, self.files)
        self.assertEqual(dropped(text, self.manifest, self.files), [])
        self.assertEqual(len(dropped(text, self.manifest, {})), 6, "five grooves and a fill")
        without_jazz = listing(*(one for one, _ in SAMPLE if one is not JAZZ))
        kept = {name: data for name, data in self.files.items() if name != "jazz.mid"}
        self.assertEqual(dropped(text, without_jazz, kept), [], "a groove taken out of the manifest may go")

    def test_a_groove_and_its_fill(self):
        """A fill is one bar, held to the same brief, and written beside its groove (ADR 0426)."""
        text = swift_file(self.manifest, self.files)
        self.assertIn("/// quick.mid: one bar of 4/4. Its fill is quick_fill.mid.", text)
        self.assertEqual(text.count("fill: DrumLane.hits(["), 1, "only where there is one")
        two = [(tick + 1920, note, velocity) for tick, note, velocity in rock()]
        for data, said in ((midi(fill() + two), "quick_fill.mid: a fill is one bar, and this is two"),
                           (midi(fill() + [(494, 36, HARD)]), "quick_fill.mid: bar 1, beat 2: the kick is 14 ticks"),
                           (None, "quick_fill.mid: it's the fill of quick.mid, and it isn't in this folder")):
            files = {**self.files, "quick_fill.mid": data}
            with self.assertRaisesRegex(Refused, said):
                swift_file(self.manifest, {name: each for name, each in files.items() if each})

    def test_one_written_by_hand_keeps_its_place(self):
        """Its place in the list is said here, its hits in DrumGroove.swift, and a file under its name is refused."""
        by_hand = {"name": "jazz", "title": "Jazz", "by_hand": "jazz"}
        manifest = listing(ROCK, by_hand, BLUES)
        files = {one["file"]: self.files[one["file"]] for one in (ROCK, BLUES)}
        text = swift_file(manifest, files)
        self.assertIn("= [\n        writtenRock,\n        jazz,\n        writtenSlowBlues\n    ]", text)
        self.assertNotIn('Name("jazz")', text)
        self.assertEqual(stale(text, manifest, files), [])
        with self.assertRaisesRegex(Refused, "jazz.mid: scripts/grooves.json has no groove with this file"):
            swift_file(manifest, {**files, "jazz.mid": self.files["jazz.mid"]})

    def test_a_file_nobody_named_or_a_groove_not_filled_in(self):
        empty = listing({**ROCK, "swing": None, "detail": None})
        for files, manifest, said in (({"samba.mid": midi(rock())}, self.manifest, "samba.mid"),
                                      ({"rock.mid": midi(rock())}, empty, "swing"),
                                      ({"rock.mid": midi(rock())}, empty, "detail")):
            with self.assertRaises(Refused) as caught:
                swift_file(manifest, files)
            self.assertIn(said, str(caught.exception))

    def test_a_groove_says_how_it_feels_its_family_and_its_tempo(self):
        """What the Groove page shows of it, and how fast it's heard there (ADR 0430)."""
        for one, wrong, said in ((ROCK, {"feel": ""}, "its feel"), (ROCK, {"family": "disco"}, "its family"),
                                 (ROCK, {"tempo": None}, "its tempo"), (ROCK, {"tempo": 100.5}, "a whole number"),
                                 (ROCK, {"tempo": 141}, "from 70 to 140, beats a minute"),
                                 (BLUES, {"tempo": 60}, "from 135 to 210, eighths a minute as the metronome counts 12/8")):
            with self.assertRaisesRegex(Refused, said):
                swift_file(listing({**one, **wrong}), {one["file"]: self.files[one["file"]]})
        text = swift_file(self.manifest, self.files)
        self.assertIn('tempo: 105, family: .rockAndFunk, feel: "Like a test")', text)
        self.assertIn('tempo: 171, family: .rockAndFunk, feel: "Like a test")', text)

    def test_every_line_fits_the_apps_lint(self):
        self.assertLessEqual(max(map(len, swift_file(self.manifest, self.files).splitlines())), 120)

    def test_the_swift_the_app_compiles_is_this(self):
        self.assertEqual(SAMPLE_FILE.read_text(), sample_swift(), "run this file with --write-sample")

    def test_every_groove_in_the_manifest_can_be_written(self):
        """The manifest itself: names and files no two share, meters, kicks and swings the converter knows."""
        said = json.loads((HERE / "grooves.json").read_bytes())["grooves"]
        files = [name for one in said for name in grooves.files_of(one)]
        for shared in ([one["name"] for one in said], [one["title"] for one in said], files):
            self.assertEqual(len(set(shared)), len(shared), shared)
        for one in said:
            self.assertRegex(one["name"], r"^[a-z][a-z_]{1,39}$")
            if "by_hand" in one:
                self.assertEqual(set(one), {"name", "title", "by_hand"}, one["name"])
                continue
            self.assertIn(one["meter"], ("4/4", "3/4", "6/8", "12/8"), one["name"])
            self.assertIn(one["kick"], ("kick", "kick_jazz"), one["name"])
            self.assertIn(one["swing"], grooves.SWINGS, one["name"])
            self.assertIn(one.get("finest", 8), (8,), one["name"])
            self.assertLess(one["bpm"][0], one["bpm"][1], one["name"])
            self.assertEqual(grooves.look_reasons(one), [], one["name"])


if __name__ == "__main__":
    if sys.argv[1:] == ["--write-sample"]:
        SAMPLE_FILE.write_text(sample_swift())
        print(f"wrote {SAMPLE_FILE.relative_to(HERE.parent)}")
    else:
        unittest.main()
