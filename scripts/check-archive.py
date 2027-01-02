#!/usr/bin/env python3
"""Hold every type the app decodes to the rule that keeps older files readable.

A Swift property default does not survive a missing key. The synthesised decoder asks for every
non-optional key, whatever default sits beside it, so `var things: [Thing] = []` added to a record today
makes every file written before today throw `keyNotFound`, and that fails the whole backup, not one row.
ADR 0205 D5 found it with two fields already in; ADR 0212 D3 set the shapes an added field may take.
`var thing: String`, with no default at all, is the same fault and the likelier one: the compiler asks the
builder for a value and says nothing about older files. No round-trip test shows either, because a file
written and read in one run always has the key.

So in every type the app decodes, each property is one of:

  * Optional;
  * a collection with its own `KeyedDecodingContainer.decode(_:forKey:)` overload (ADR 0212 D3);
  * in FIRST_VERSION: a key the type has needed since the first build that wrote one.

A type with its own `init(from:)` is held to the same list by the keys it reads with a plain `try decode`.

    scripts/check-archive.py           check the app
    scripts/check-archive.py --list    print every type it walked and the keys each needs, as FIRST_VERSION is

The decisions are in ADR 0391. A script and not a test, so it runs in the pre-push hook's default tier and before CI starts a build.
Stdlib only, under a second. It checks itself first, on small samples, every time it runs.
"""
import argparse
import collections
import os
import re
import sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RECORDS = "Pocket/Core/Export/"

# The keys each type has needed since the first build that wrote one. Two promises in one list: every file
# ever written has these keys, and every build ever shipped fails without them.
#
# **Never add a key to the line of a type that has shipped.** That is the fault this script exists to catch,
# with the alarm turned off. A new type gets a new line, in the commit that adds it.
FIRST_VERSION = {
    # The backup (practice.json) and the file someone sends (.redmoonpractice).
    "CustomSkillRecord": "uid name info dateAdded",
    "ExerciseRecord": "uid name notes tags isFavorite dateAdded currentTempo targetTempo beatsPerBar "
                      "noteValue accentBeats subdivisionRaw templateRaw instrumentRaw rampStepBPM "
                      "rampIntervalCount rampIntervalUnitRaw dwellIntervals includeBackoff rampReachSteps "
                      "rampBackoffSteps awayFromInstrument clickEnabled clickBPM linkedSongIDs references",
    "FrettedNote": "string fret",
    "GoalRecord": "uid title weight skillIDs isMet dateAdded",
    "JournalEntryRecord": "uid createdAt text kindRaw",
    "LeadIn": "join from",
    "LongTermGoalRecord": "uid title skillIDs order isMet dateAdded",
    "LoopRecord": "uid name start end speed repeats loopTypeRaw tags isFavorite isBackingTrack "
                  "automatorEnabled automatorTargetSpeed automatorStepCount automatorLoopsPerStep "
                  "rampWarmupSteps rampReachSteps rampBackoffSteps rampRepsPerStep rampDwellIntervals "
                  "includeBackoff references",
    "LoopSpanChangeRecord": "uid changedAt start end previousStart previousEnd",
    "MarkerRecord": "uid seconds label",
    "MetronomePresetRecord": "uid name createdAt bpm beatsPerBar noteValue accentBeats",
    "MissedQuizQuestionRecord": "uid quiz missedAt",
    "QuizBestTimeRecord": "uid quizzes seconds setAt",
    "PieceLabel": "kind pitchClass notes root suffix",
    "PieceSpan": "start end",
    "PieceTranscription": "version taps",
    "PieceTranscription.Tap": "seconds",
    "PracticeArchive": "schemaVersion exportedAt appVersion includesTakeAudio songs exercises savedChords "
                       "routines goals longTermGoals practiceRuns journal takes",
    "ProfileRecord": "uid createdAt genresRaw",
    "RecordingRecord": "uid createdAt duration fileName moments",
    "ReferenceLinkRecord": "uid title note urlString order dateAdded kindRaw",
    "RoutineItemRecord": "uid order kindRaw reps usesAuthoredLength recordsTake loopRunModeRaw",
    "RoutineRecord": "uid name notes dateAdded isFavorite items references",
    "SavedChordRecord": "uid name createdAt",
    "SavedProgressionRecord": "uid name createdAt",
    "SchemaVersionProbe": "schemaVersion",
    "SessionRecord": "id startedAt durationSeconds kind",
    "SharedBlockPlaceholder": "itemUID label",
    "SharedPractice": "schemaVersion kindRaw exportedAt appVersion exercises placeholders",
    "SnagRecord": "uid markedAt seconds",
    "SongRecord": "sourceID sourceRaw title artist album genre key comment collections extraDownbeatSeconds "
                  "beatsPerBar noteValue showsGridlines duration loops markers references",
    "TakeNoteRecord": "uid time text createdAt",
    "WrittenTabRecord": "uid title createdAt changedAt",
    # What an exercise, a chord, a progression or a tab holds: kept as JSON, and nested in both files.
    "ArpeggioRun": "version qualityRaw rootPitchClass position octaves roundTrip notesPerBeat",
    "ChordChange": "voicing beats",
    "ChordInScaleQuestion": "key position numeral strings asksFor numbers instrument",
    "ChordLoop": "bars key",
    "ChordProgression": "version changes",
    "ChordToneQuestion": "quality root frets ringed",
    "ChordVoicing": "name frets",
    "FillQuestion": "steps tonic isMinor chips hidden",
    "FindTheNoteQuestion": "pitchClass options instrument",
    "FinishTheScaleQuestion": "root scale position missing instrument",
    "FretNote": "string fret",
    "FretboardContent": "kind run scale arpeggio triads drill",
    "FretboardDrill": "version notesPerBeat notes stringCount",
    "FretboardRun": "version fingers baseFret fromString toString roundTrip notesPerBeat",
    "GapQuestion": "interval direction first choices",
    "LoopChord": "letter",
    "LoopSplit": "beat",
    "MakeTheModeQuestion": "root mode position instrument",
    "NameTheNoteQuestion": "range spot instrument",
    "NeckSpot": "string fret",
    "NumbersQuestion": "key numeral asksFor numbers",
    "Numeral": "semitones isMinor",
    "ProgressionStep": "semitones",
    "QuizQuestion": "quiz question",
    "SavedProgressionPayload": "steps",
    "ScaleRun": "version scaleRaw rootPitchClass position octaves roundTrip notesPerBeat",
    "SessionUnitRef": "uid title kindRaw",
    "QuizTimedRound": "quizzes settings length instrument",
    "StayInPositionQuestion": "steps tonic isMinor strings lowest instrument",
    "StrumChordSheet": "version strumPattern chordProgression",
    "StrumPattern": "version slotsPerBeat slots",
    "TabMeter": "beats noteValue",
    "TabSection": "start name",
    "TriadQuestion": "root isMinor notes instrument",
    "TriadRun": "version",
    "TriadRun.Progression": "name steps",
    "TwoNotesQuestion": "ask root interval target choices instrument",
    "WhichChordQuestion": "quality root frets kinds plays",
    "WhichQuestion": "options templates answer tonic isMinor",
    "WhichScaleQuestion": "root scale scales",
    "WrittenTabPayload": "labels",
    # Settings and small files.
    "DiagnosticEvent": "id kind date",
    "LastPlayedClick": "bpm beatsPerBar noteValue accentBeats",
    "OracleReadingText": "paragraphs source",
    "OracleReadingText.Paragraph": "text isQuotedFromPlayer",
    "PracticeReminderPlan.Schedule": "isOn weekdays hour minute",
    "PuzzleAnswers": "places",
    "PuzzleAnswers.Place": "question",
    "ReferenceDestination": "id kind name",
    "ReviewPromptPlan.Ask": "askedAt version",
    "ShareInboxItem": "id savedAt title note",
    "ShareOwnerSnapshot": "standing appearance places fullOfFiles",
    "TextFace.Choice": "isPlain isBold",
    "WidgetPuzzles": "decks",
    "WidgetPuzzles.Choice": "text spoken",
    "WidgetPuzzles.Deck": "puzzle madeFrom questions",
    "WidgetPuzzles.Dot": "string fret role answer",
    "WidgetPuzzles.Neck": "strings muted first dots",
    "WidgetPuzzles.Question": "id title spoken choices answer right wrong kept",
    "WidgetPuzzles.Tile": "text line",
    "WidgetSnapshot": "theme click tuner",
    "WidgetSnapshot.LastClick": "bpm marking meter",
    "WidgetSnapshot.LastSong": "id title artist practised bars loops",
    "WidgetSnapshot.LoopMark": "start end slot",
    "WidgetSnapshot.RemindedRoutine": "id name size shortSize symbols schedule",
    "WidgetSnapshot.Reminders": "routines isLocked isSilent",
    "WidgetSnapshot.TunerSetting": "line strings",
}

# What a property can be that the app doesn't declare. Any other name the walk can't find is a failure, so a
# type it lost can't pass as a type with nothing in it.
SWIFT_TYPES = set("Bool Data Date Double Float Int Set String TimeInterval UInt8 URL UUID".split())

NOISE = re.compile(r'//[^\n]*|/\*.*?\*/|"""(?:\\.|[^\\])*?"""|"(?:\\.|[^"\\\n])*"', re.S)
DECLARATION = re.compile(r"\b(struct|class|enum|actor|extension)\s+([A-Z][\w.]*)\s*(<[^{]*?>)?\s*(:[^{]*?)?\{")
PROPERTY = re.compile(r"^[ \t]*(?:@\w+(?:\([^)\n]*\))?[ \t]+)*((?:\w+(?:\(\w+\))?[ \t]+)*?)(?:var|let)[ \t]+"
                      r"(\w+)([^\n]*)$", re.M)
ROOT = re.compile(r"\.decode\(\s*\[?([A-Z][\w.]*)\]?\.self\s*,\s*from:")
OVERLOAD = re.compile(r"func\s+decode\(\s*_\s+\w+:\s*([^,]+?)\.Type\s*,\s*forKey")
OWN_DECODER = re.compile(r"\binit\(from\s+\w+:\s*(?:any\s+)?Decoder\)[^{]*\{")
# A key a hand-written decoder can't do without: read under a `try`, which may stand in front of a whole call and
# not of the read. One under `try?` is nothing when it's missing, so it isn't here.
PLAIN_READ = re.compile(r"(?<!try\? )(?<![\w.])[\w.]+\.(?:decode|nested\w+)\([^()]*?forKey:\s*([\w.]+)")
DECODED = re.compile(r"(?<!keyedBy: )\b([A-Z][\w.]*)\??\]?\??\.self\b|\b([A-Z][\w.]*)\(from:\s*decoder\)")

Declaration = collections.namedtuple("Declaration", "kind name conforms path line body")
Walked = collections.namedtuple("Walked", "name home needs inner own problems")


# --- reading Swift ----------------------------------------------------------

def quiet(text):
    """`text` with comments and the insides of strings blanked, and every line still where it was."""
    return NOISE.sub(lambda hit: re.sub(r'[^\n"]' if hit.group(0)[0] == '"' else r"[^\n]", " ", hit.group(0)), text)


def closing(text, opening, path=""):
    """Where the brace at `opening` is closed."""
    depth = 0
    for index in range(opening, len(text)):
        depth += (text[index] == "{") - (text[index] == "}")
        if depth == 0:
            return index
    raise ValueError("%s:%d: a brace that never closes, so this check can't read the file"
                     % (path, text.count("\n", 0, opening) + 1))


def surface(body):
    """`body` with whatever its own braces hold blanked: only the type's own members are left to read."""
    out, depth = [], 0
    for char in body:
        depth -= char == "}"
        out.append(char if depth == 0 or char == "\n" else " ")
        depth += char == "{"
    return "".join(out)


class Source:
    """The app's Swift, `{path: text}`, parsed a file at a time as the walk asks for a type."""

    def __init__(self, files):
        self.files, self.parsed, self.homes = files, {}, collections.defaultdict(set)
        for path, text in files.items():
            for name in re.findall(r"\b(?:struct|class|enum|actor|extension)\s+([A-Z][\w.]*)", text):
                self.homes[name.split(".")[-1]].add(path)

    def declarations(self, path):
        if path not in self.parsed:
            self.parsed[path], text = [], quiet(self.files[path])
            waiting = [(0, len(text), "")]
            while waiting:
                start, end, outer = waiting.pop()
                hit = DECLARATION.search(text, start, end)
                if not hit:
                    continue
                close = closing(text, hit.end() - 1, path)
                name = (outer + "." if outer else "") + hit.group(2)
                self.parsed[path].append(Declaration(
                    hit.group(1), name, set(re.findall(r"\w+", hit.group(4) or "")), path,
                    text.count("\n", 0, hit.end()) + 1, text[hit.end():close]))
                waiting += [(hit.end(), close, name), (close + 1, end, outer)]
        return self.parsed[path]

    def type(self, name, scope=""):
        """What `name` means inside `scope`: the declaration, then its extensions, or nothing."""
        outer = scope.split(".") if scope else []
        for depth in range(len(outer), -1, -1):
            full = ".".join(outer[:depth] + [name])
            found = [each for path in sorted(self.homes[name.split(".")[-1]])
                     for each in self.declarations(path) if each.name == full]
            found.sort(key=lambda each: each.kind == "extension")
            if found and found[0].kind != "extension":
                return found
        return []

    def overloads(self):
        """The collections `ArchiveCoding.swift` reads as empty when the key is missing."""
        return {re.sub(r"\s", "", kind) for path in self.homes["KeyedDecodingContainer"]
                for each in self.declarations(path) if each.name == "KeyedDecodingContainer"
                for kind in OVERLOAD.findall(each.body)}

    def coding_keys(self, home):
        """The properties a type's own `CodingKeys` names, or `None` when it leaves them to the compiler."""
        for each in self.declarations(home.path):
            if each.name == home.name + ".CodingKeys":
                return set(re.findall(r"(?:\bcase\b|,)\s*(\w+)", each.body))
        return None


def another(rest):
    """Whether what follows a property's name goes on to a second property, on the same line."""
    depth = 0
    for char in rest.replace("->", ""):
        depth += (char in "([<") - (char in ")]>")
        if char == "," and depth == 0:
            return True
    return False


def said_by(value):
    """The type of a property that leaves it to its value, or "" when the value doesn't say.

    `= Thing()` and `= Thing.usual` name one the walk has to follow. A plain number, string or flag, or a list of
    them, names nothing of the app's.
    """
    named = re.match(r"\s*((?:[A-Z]\w*\.)*[A-Z]\w*)[.(]", value)
    if named:
        return named.group(1)
    plain = re.match(r'\s*(\[?)\s*(?:(")|-?\d|(?:true|false)\b)', value)
    if not plain:
        return ""
    return ("[%s]" if plain.group(1) else "%s") % ("String" if plain.group(2) else "Int")


def stored(home):
    """`[(name, type, line)]` for the properties a type stores: not the static ones, not the computed ones."""
    found, flat = [], surface(home.body)
    for hit in PROPERTY.finditer(flat):
        rest = hit.group(3)
        equals = re.search(r"(?<![=!<>])=(?!=)", rest)
        written = rest[:equals.start()] if equals else rest
        if "static" in hit.group(1).split():
            continue
        if "{" in written:
            inside = home.body[hit.start(3) + written.index("{") + 1:].split(None, 1)
            if not inside or inside[0] not in ("didSet", "willSet"):
                continue
            written = written[:written.index("{")]
        kind = re.sub(r"\s", "", written).lstrip(":") or said_by(rest[equals.end():] if equals else "")
        found.append((hit.group(2), kind + ("," if another(rest) else ""),
                      home.line + flat.count("\n", 0, hit.start(2))))
    return found


def miscounted(home, text):
    """Whether a plain count of the type's `var` and `let` lines disagrees with what `stored` had to read.

    The second opinion: it knows nothing about braces, comments or strings, so a slip in any of those shows
    up here as two numbers and not as a type that quietly has fewer properties.
    """
    lines = text.split("\n")
    margin = re.match(r"\s*", lines[home.line - 1]).group(0) + "    "
    plain = sum(bool(re.match(margin + r"(?:@\w+ )?(?:\w+(?:\(\w+\))? )*?(?:var|let) \w", line))
                for line in lines[home.line:home.line + home.body.count("\n")])
    if "\n" not in home.body:  # `struct Item: Decodable { let detail: String? }`
        plain = len(re.findall(r"\b(?:var|let) \w", home.body))
    read = len(PROPERTY.findall(surface(home.body)))
    return None if plain == read else "%s:%d %s: read %d properties, and a plain count of its lines finds %d" % (
        home.path, home.line, home.name, read, plain)


# --- the walk ---------------------------------------------------------------

def read_type(types, source, overloads):
    """What one type needs, what it decodes in turn, and what is wrong with it whatever its history."""
    home, needs, problems = types[0], {}, []
    kept = stored(home) if home.kind in ("struct", "class") else []
    inner = {name for _name, kind, _line in kept for name in re.findall(r"[A-Z][\w.]*", kind)}
    own = next((each.body[hit.end():closing(each.body, hit.end() - 1)] for each in types
                for hit in [OWN_DECODER.search(surface(each.body))] if hit), None)
    if kept:
        problems += filter(None, [miscounted(home, source.files[home.path])])
    problems += ["%s:%d %s.%s: one property to a line, or this check can't follow the ones after it"
                 % (home.path, line, home.name, name) for name, kind, line in kept if kind.endswith(",")]
    if own is not None:
        named = PLAIN_READ.findall(own)
        needs = {key[1:]: home.line for key in named if key.startswith(".")}
        problems += ["%s reads %s in its own init(from:): name the key there as `.key`, or this check can't follow it"
                     % (home.name, key) for key in named if not key.startswith(".")]
        inner = {one or other for one, other in DECODED.findall(own)} | {
            name for name in inner if source.type(name, home.name)}
        problems += ["%s.%s is never named in its own init(from:), so it is lost on the way in" % (home.name, name)
                     for name, _kind, _line in kept if not re.search(r"\b%s\b" % name, own)]
        return Walked(home.name, home, needs, inner, own, problems)
    if home.kind == "enum" and re.search(r"\bcase\s[^\n]*\w\(", surface(home.body)):
        problems.append("%s:%d %s carries values and leaves its decoder to the compiler: write its init(from:), or "
                        "this check can't follow it" % (home.path, home.line, home.name))
    keys, inner = source.coding_keys(home), set()
    for name, kind, line in kept:
        if keys is not None and name not in keys:
            if home.path.startswith(RECORDS):
                problems.append("%s.%s is not in its CodingKeys, so it compiles and never travels" % (home.name, name))
            continue
        if not kind:
            problems.append("%s:%d %s.%s: write its type, or this check can't follow it"
                            % (home.path, line, home.name, name))
        inner |= set(re.findall(r"[A-Z][\w.]*", kind))
        if not kind.endswith("?") and kind not in overloads:
            needs[name] = line
    return Walked(home.name, home, needs, inner, own, problems)


def walk(source):
    """Every type a decode reaches, as `{name: Walked}`, and everything that kept the walk from being whole."""
    walked, problems, waiting, overloads = {}, [], [], source.overloads()
    for path in sorted(source.files):
        if ".decode(" in source.files[path]:
            waiting += [(name, "", path, True) for name in ROOT.findall(quiet(source.files[path]))]
    if not waiting:
        problems.append("found no `.decode(Type.self, from:)` anywhere, so nothing was checked")
    while waiting:
        name, scope, asked_by, by_compiler = waiting.pop(0)
        types = source.type(name, scope)
        if not types:
            if name not in SWIFT_TYPES and len(name) > 1:  # one letter is a generic's own name
                problems.append("%s decodes %s, and this check can't find where it is declared" % (asked_by, name))
            continue
        conforms = set().union(*(each.conforms for each in types))
        if types[0].name in walked:
            continue
        if not conforms & {"Codable", "Decodable"}:
            if by_compiler:  # a decoder written by hand names types it never decodes
                problems.append("%s decodes %s, and nothing here says it's Codable: say so where it's declared"
                                % (asked_by, types[0].name))
            continue
        found = read_type(types, source, overloads)
        walked[found.name] = found
        problems += found.problems
        waiting += [(each, found.name, found.name, found.own is None) for each in sorted(found.inner)]
    for path, text in sorted(source.files.items()):
        if path.startswith(RECORDS):
            problems += ["%s: nothing decoded from a file reaches %s" % (path, name)
                         for name in re.findall(r"^struct (\w+Record)\b", text, re.M) if name not in walked]
    return walked, problems


def check(files, first):
    """`(walked, problems)` for the Swift in `files`, held to the list `first`."""
    source = Source(files)
    walked, problems = walk(source)
    for name, each in sorted(walked.items()):
        where = "%s:%%d %s.%%s" % (each.home.path, name)
        listed = set(first.get(name, "").split())
        if each.needs and name not in first:
            problems.append("%s is new to FIRST_VERSION. In the commit that adds it, and only then, add\n"
                            "          %s" % (name, line_for(each)))
            continue
        for key in [key for key in each.needs if key not in listed]:
            problems.append(where % (each.needs[key], key) + ": files written before it don't have it, and each "
                            "would fail to open whole. Make it Optional, or %s (ADR 0212 D3)." %
                            ("read it with decodeIfPresent" if each.own is not None else
                             "give a collection its overload in ArchiveCoding.swift"))
        for key in sorted(listed - set(each.needs)):
            if each.own is None or not re.search(r"\.%s\b" % key, each.own):
                problems.append(where % (each.home.line, key) + ": builds already out can't open a file without "
                                "it, so it has to stay, and stay non-optional (ADR 0188 D2 is how a key retires).")
    problems += ["FIRST_VERSION lists %s, and nothing the app decodes reaches it" % name
                 for name in sorted(set(first) - set(walked))]
    return walked, problems


def line_for(each):
    return '"%s": "%s",' % (each.name, " ".join(each.needs))


# --- checking the check -----------------------------------------------------

READS_ROOT = "let read = try JSONDecoder().decode(Root.self, from: data)\n"
OWN = "    init(from decoder: Decoder) throws {\n        let box = try decoder.container(keyedBy: Keys.self)\n%s    }\n"

# (what it shows, the lines inside `struct Root: Codable`, the Swift after it, what the problem must say)
SAMPLES = [
    ("a key from the first version", "", "", None),
    ("a collection with a default", "    var gear: [String] = []\n", "", "Root.gear: files written before"),
    ("a number with a default", "    var capo: Int = 0\n", "", "Root.capo: files written before"),
    ("a default with no type", "    var capo = 0\n", "", "Root.capo: files written before"),
    ("no default at all", "    var capo: Int\n", "", "Root.capo: files written before"),
    ("a let", "    let capo: Int\n", "", "Root.capo: files written before"),
    ("a private(set) var", "    private(set) var capo: Int\n", "", "Root.capo: files written before"),
    ("an Optional", "    var capo: Int?\n    var gear: [String]?\n", "", None),
    ("a collection with its overload", "    var tags: [Tag] = []\n",
     "struct Tag: Codable {\n    var label: String?\n}\nextension KeyedDecodingContainer {\n"
     "    func decode(_ type: [Tag].Type, forKey key: Key) throws -> [Tag] { [] }\n}\n", None),
    ("the wrong overload", "    var tags: [Tag] = []\n",
     "struct Tag: Codable {\n    var label: String?\n}\nextension KeyedDecodingContainer {\n"
     "    func decode(_ type: [Other].Type, forKey key: Key) throws -> [Other] { [] }\n}\n",
     "Root.tags: files written before"),
    ("what isn't stored", "    static let current = 1\n    var isNew: Bool { uid.isEmpty }\n"
     "    // var capo: Int = 0\n    var note: String? // = {\n", "", None),
    ("a record inside a record", "    var tags: [Tag]?\n", "struct Tag: Codable {\n    var label: String\n}\n",
     "Tag is new to FIRST_VERSION"),
    ("a type the walk can't find", "    var tags: [Tag]?\n", "", "can't find where it is declared"),
    ("a record only its value names", "    var tag = Tag()\n", "struct Tag: Codable {\n    var label = \"\"\n}\n",
     "Tag is new to FIRST_VERSION"),
    ("a value that names no type", "    var tag = usual\n", "", "Root.tag: write its type"),
    ("its own decoder, tolerant", "    var capo = 0\n" + OWN % "        uid = try box.decode(String.self, forKey: "
     ".uid)\n        capo = try box.decodeIfPresent(Int.self, forKey: .capo) ?? 0\n", "", None),
    ("its own decoder, strict", "    var capo = 0\n" + OWN % "        uid = try box.decode(String.self, forKey: "
     ".uid)\n        capo = try box.decode(Int.self, forKey: .capo)\n", "", "Root.capo: files written before"),
    ("its own decoder, one try over the call", "    var capo = 0\n" + OWN % "        try self.init(uid: box.decode("
     "String.self, forKey: .uid),\n                      capo: box.decode(Int.self, forKey: .capo))\n", "",
     "Root.capo: files written before"),
    ("its own decoder, a missing key let go", "    var capo = 0\n" + OWN % "        uid = try box.decode(String.self, "
     "forKey: .uid)\n        capo = (try? box.decode(Int.self, forKey: .capo)) ?? 0\n", "", None),
    ("its own decoder, a key named another way", "    var capo = 0\n" + OWN % "        uid = try box.decode("
     "String.self, forKey: .uid)\n        capo = try box.decode(Int.self, forKey: Keys.capo)\n", "",
     "reads Keys.capo in its own init(from:)"),
    ("two properties on one line", "    var capo: Int, tuning: String?\n", "", "Root.capo: one property to a line"),
    ("two values on one line", "    var capo = 0, tuning = 1\n", "", "Root.capo: one property to a line"),
    ("a value with a comma in it", "    var gear: [String]? = [\"strat\", \"amp\"]\n", "", None),
    ("a case that carries a value", "    var ask: Ask?\n", "enum Ask: Codable {\n    case plain\n    case tag(String)\n"
     "}\n", "Ask carries values and leaves its decoder to the compiler"),
    ("a case that carries nothing", "    var ask: Ask?\n", "enum Ask: String, Codable {\n    case plain, loud\n}\n",
     None),
    ("a type that doesn't say it's Codable", "    var tag: Tag?\n", "struct Tag: Kept {\n    var label: String\n}\n"
     "protocol Kept: Codable {}\n", "Root decodes Tag, and nothing here says it's Codable"),
    ("its own decoder, forgetful", "    var capo = 0\n" + OWN % "        uid = try box.decode(String.self, "
     "forKey: .uid)\n", "", "Root.capo is never named in its own init(from:)"),
    ("a CodingKeys that leaves one out", "    var capo: Int?\n    enum CodingKeys: String, CodingKey {\n"
     "        case uid = \"id\"\n    }\n", "", "Root.capo is not in its CodingKeys"),
    ("a property lost between two braces in strings", "    var open: String? = #\"a \" { \"#\n    var capo: Int = 0\n"
     "    var shut: String? = #\"a \" } \"#\n", "", "read 2 properties, and a plain count of its lines finds 4"),
    ("a brace lost in a string", "    var open: String? = #\"a \" { \"#\n", "", "a brace that never closes"),
    ("a record nothing reads", "", "struct LostRecord: Codable {\n    var uid: String\n}\n", "reaches LostRecord"),
]


def self_test():
    """Every sample above, right and wrong, and the three ways the whole check could pass on nothing."""
    failures = []

    def expect(title, files, first, wanted):
        try:
            _walked, problems = check(files, first)
        except ValueError as error:
            problems = [str(error)]
        said = "\n".join(problems)
        if (wanted is None and problems) or (wanted is not None and wanted not in said):
            failures.append("%s: wanted %s, got %s" % (title, wanted or "nothing", said or "nothing"))

    for title, inside, after, wanted in SAMPLES:
        swift = "struct Root: Codable {\n    var uid: String\n" + inside + "}\n" + after + READS_ROOT
        expect(title, {RECORDS + "Sample.swift": swift}, {"Root": "uid"}, wanted)
    whole = {RECORDS + "Sample.swift": "struct Root: Codable {\n    var uid: String\n}\n" + READS_ROOT}
    expect("no Swift at all", {}, {}, "found no `.decode(")
    expect("a type that has gone", whole, {"Root": "uid", "Gone": "uid"}, "lists Gone")
    expect("a key that has gone", whole, {"Root": "uid name"}, "Root.name: builds already out")
    return failures


# --- running it -------------------------------------------------------------

def swift_files():
    files = {}
    for base, _folders, names in os.walk(os.path.join(REPO, "Pocket")):
        for name in names:
            if name.endswith(".swift"):
                path = os.path.join(base, name)
                with open(path, encoding="utf-8") as handle:
                    files[os.path.relpath(path, REPO)] = handle.read()
    return files


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--list", action="store_true", help="print each type's line for FIRST_VERSION, then exit")
    args = parser.parse_args()

    broken = self_test()
    if broken:
        print("check-archive: this check no longer works, so it can say nothing about the app:")
        print("\n".join("      " + each for each in broken))
        return 1
    try:
        walked, problems = check(swift_files(), FIRST_VERSION)
    except ValueError as error:
        walked, problems = {}, [str(error)]
    if args.list:
        print("\n".join("    " + line_for(each) for _name, each in sorted(walked.items()) if each.needs))
        return 0
    if problems:
        print("\n".join("      " + each for each in problems))
        print("\ncheck-archive: FAILED. An older file has to open (ADR 0205 D5, 0212).")
        return 1
    print("check-archive: passed. %d types the app decodes, %d keys they need, %d samples."
          % (len(walked), sum(len(each.needs) for each in walked.values()), len(SAMPLES) + 3))
    return 0


if __name__ == "__main__":
    sys.exit(main())
