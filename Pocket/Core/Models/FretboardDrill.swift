import Foundation

/// How a fretboard note is sounded (ADR 0065) — carried on each note so a legato run can show a
/// hammer-on/pull-off differently from a picked note, and so the accessibility read is honest.
/// Generic common-practice vocabulary (T8), never anyone's protected expression. Optional on a
/// note: `nil` means an ordinary picked/struck note, the common case, so most drills stay terse.
enum FretTechnique: String, CaseIterable, Identifiable, Codable, Hashable {
    /// Struck normally with the pick / finger — the default when a note carries no technique.
    case pick
    /// Sounded by hammering the fretting finger down without picking (legato).
    case hammerOn
    /// Sounded by pulling the fretting finger off to a lower note (legato).
    case pullOff
    /// Sounded by sliding into the note from an adjacent fret.
    case slide

    var id: String { rawValue }

    /// Short spoken/label form for accessibility and any future badge.
    var label: String {
        switch self {
        case .pick: return "Pick"
        case .hammerOn: return "Hammer-on"
        case .pullOff: return "Pull-off"
        case .slide: return "Slide"
        }
    }
}

/// One note in a fretboard drill: which `string` (0 = high e … 5 = low E, top-to-bottom as a tab
/// staff reads) and which `fret` (0 = open), with an optional articulation. A plain value so the
/// timing math over a sequence of these stays pure (T5).
struct FretNote: Codable, Equatable, Hashable {
    /// 0 = high e (top row) … 5 = low E (bottom row). Matches how a tab staff and the renderer stack
    /// the strings.
    var string: Int
    /// Absolute fret number; 0 = open string.
    var fret: Int
    /// How the note is sounded; `nil` reads as an ordinary picked note.
    var technique: FretTechnique?
    /// A bend drawn in Draw your own (ADR 0336 D6), in semitones (1…3), under the keys `FrettedNote` writes
    /// (ADR 0288 D3): `bend` for a bend held, `release` for one let back down to the fret, and `preBend` when
    /// the string was bent before the pick. `vibrato` is `true` or absent. All four are **optional and
    /// written only when set**, so a plain note encodes exactly as before, a payload from before them decodes
    /// unchanged, and an older build ignores them and plays the fret. Read them through `fretted`.
    var bend: Int?
    var release: Int?
    var preBend: Bool?
    var vibrato: Bool?
    /// A quarter-step bend, `true` or absent, and a slide off the end, `down` or `up` (ADR 0420 D5): optional and
    /// written only when set, like the four above. A string and not a `SlideOff`, since a value a build doesn't
    /// know would fail the whole drill's decode.
    var quarterBend: Bool?
    var slideOff: String?
    /// **Held on from the note before**, not sounded again (ADR 0341 D4): a tie, drawn as `(7)` with an arc.
    /// Only on a note at the same string and fret as the slot before it. `true` or absent, like `vibrato`, so
    /// an untied note encodes as before and an older build ignores it and picks the note again.
    var tied: Bool?

    init(string: Int, fret: Int, technique: FretTechnique? = nil) {
        self.string = string
        self.fret = fret
        self.technique = technique
    }
}

/// A **fretboard template's** content (ADR 0065 T4): a small, self-contained *recipe* of notes laid
/// on an evenly-spaced beat grid — the shared surface for warm-ups (spider walks), scales, picking
/// and legato runs (ADR 0065 build 2, "build once, reuse many"). Persisted as the opaque
/// `Exercise.templatePayload: Data?` blob, never a child `@Model`, because the payload is never
/// relationally queried; it carries its own `version` so the schema evolves with a decode-time
/// upgrade and no store migration (T4).
///
/// **Grid, not free beats.** The drills the fretboard serves are even runs — one note per
/// subdivision — so this narrows ADR 0065 T4's `{string, fret, beat}` events to an evenly-gridded
/// list (`beat = index / notesPerBeat`), reusing the exact wrap/active-index timing proven for
/// `StrumPattern`. Arbitrary-beat events are deferred until a drill actually needs an uneven rhythm.
/// Which note is sounding at a moment is **pure timing math** (`activeNoteIndex(atBeat:)`),
/// SwiftUI-free and unit-tested (T5); the fretboard view is only a skin over it.
struct FretboardDrill: Codable, Equatable {
    /// The schema version this build writes. Bump when the encoded shape changes, and add a
    /// decode-time upgrade rather than a store migration (T4).
    static let currentVersion = 1

    /// The version the blob was encoded at — for a future decode-time upgrade. A blob from a newer
    /// build best-effort decodes; if it can't, `Exercise`'s accessor returns nil and the run falls
    /// back to the metronome renderer (T5).
    var version: Int
    /// Evenly-spaced notes per beat — 1 = one per beat, 2 = eighths, 3 = triplets, 4 = sixteenths.
    /// Clamped to at least 1 so the grid never divides by zero.
    var notesPerBeat: Int
    /// One cycle of notes, in order. `nil` is a rest — the hand keeps time but nothing sounds — so
    /// the grid can carry gaps like `StrumPattern`'s rests.
    var notes: [FretNote?]
    /// How long each slot lasts, rests included, in twelfths of a beat (ADR 0341 D5), parallel to `notes`:
    /// a drawn run with a length per note. **Written only when the run is uneven**: `nil` is the even grid
    /// above, one slot every `1 / notesPerBeat` of a beat, so every drill from before this encodes and plays
    /// exactly as it did. With lengths, `notesPerBeat` is the **fastest** note's rate, the one the command
    /// tempo is counted in (ADR 0121), and an older build, which ignores this key, plays every slot at that
    /// rate. Read it through `unevenLengths`, which turns away a list that doesn't fit the notes.
    var lengths: [Int]?
    /// How many strings the board draws (6 for standard guitar). Stored so a future 7-string or bass
    /// drill round-trips; clamped to at least 1.
    var stringCount: Int
    /// The **root pitch class** (0 = C … 11 = B) when the drill has a tonal centre — a scale or
    /// arpeggio run sets it so the renderer can light the root notes; a spider walk or picking
    /// pattern leaves it `nil` (no root to mark). Optional so legacy blobs decode unchanged.
    var rootPitchClass: Int?
    /// The **pass index** each note belongs to (ADR 0083 S2b — "pass focus"), parallel to `notes` and
    /// the same length: a multi-pass climbing run tags every note with the pass that emitted it, so the
    /// renderer can keep the pass being played at full strength and fade the others to a ghost. `nil`
    /// for every non-run drill (scales, arpeggios, custom hand-authored) and for a single-pass run's
    /// callers that don't populate it; a single-pass run fills one uniform group, which reads as "no
    /// dimming." **Transient — never encoded** (omitted from `CodingKeys`): it is a pure generation
    /// artifact re-derived on each `expanded()`, so there is no persisted-shape change and no store
    /// migration, and a decoded drill always comes back `nil` (an implicitly-`nil` optional, which the
    /// synthesized `Decodable` uses as the default for the omitted key).
    var noteGroups: [Int]?
    /// The open-string MIDI the board is tuned to, **highest-first** — the instrument's tuning when this
    /// drill was generated for one (ADR 0116 S5), else `nil` ⇒ guitar. The renderer resolves each note's
    /// pitch class / root against it, so a bass board labels in bass tuning. **Transient — never encoded**
    /// (omitted from `CodingKeys`, like `noteGroups`): a pure render concern the generator and
    /// `FretboardContent.drill(instrument:)` stamp on, so no persisted-shape change; a decoded `.custom`
    /// bass drill is re-stamped from its exercise's instrument at render time.
    var openMidi: [Int]?
    /// The spelling this drill's **key** demands (ADR 0123) — a scale or arpeggio run stamps it from its
    /// own tonal centre, so a B♭-rooted board labels "B♭", never "A♯". `nil` means the key doesn't decide
    /// (a rootless spider walk or picking pattern, or the C / F♯-G♭ positions the circle leaves open) and
    /// the renderer falls back to the user's accidental preference. **Transient — never encoded**
    /// (omitted from `CodingKeys`, like `noteGroups` and `openMidi`): a pure render concern re-derived on
    /// each `expanded()`, so there is no persisted-shape change and no store migration.
    var keySpelling: NoteSpelling?
    /// The frets a Triads run is kept between (ADR 0313 D6), both ends included, which the board shades and
    /// keeps in view. `nil` for every other drill. **Transient — never encoded**, like the three above: the
    /// run re-derives it on each expansion.
    var shadedFrets: ClosedRange<Int>?
    /// The chords a Triads run plays, each with its slots (ADR 0313): the board names the one under the hand,
    /// colours its notes and rings its root. `nil` for every other drill. **Transient — never encoded**.
    var chords: [DrillChord]?
    /// The notes that sound **with** each slot's own (ADR 0313 D8), parallel to `notes`: a Triads run played
    /// Together puts the shape's bass in the slot and its other two notes here, so the board lights all
    /// three at once and holds them. `activeNoteIndex` is unchanged; a companion is lit with its slot.
    /// `nil` for every drill that plays one note at a time. **Transient — never encoded**.
    var companions: [[FretNote]]?
    /// The slots that bring one pass home (ADR 0414 D2): an up-and-back run going straight on leaves its
    /// first note off the end, and Hear plays it. `nil` for a run that already ends where it should.
    /// **Transient — never encoded**.
    var homeSlots: Range<Int>?

    init(notesPerBeat: Int,
         notes: [FretNote?],
         stringCount: Int = 6,
         rootPitchClass: Int? = nil,
         noteGroups: [Int]? = nil,
         openMidi: [Int]? = nil,
         keySpelling: NoteSpelling? = nil,
         shadedFrets: ClosedRange<Int>? = nil,
         chords: [DrillChord]? = nil,
         companions: [[FretNote]]? = nil,
         lengths: [Int]? = nil,
         version: Int = FretboardDrill.currentVersion) {
        self.version = version
        self.notesPerBeat = max(1, notesPerBeat)
        self.notes = notes
        self.lengths = Self.storedLengths(lengths, count: notes.count, notesPerBeat: max(1, notesPerBeat))
        self.stringCount = max(1, stringCount)
        self.rootPitchClass = rootPitchClass.map { (($0 % 12) + 12) % 12 }
        self.noteGroups = noteGroups
        self.openMidi = openMidi
        self.keySpelling = keySpelling
        self.shadedFrets = shadedFrets
        self.chords = chords
        self.companions = companions
    }

    /// Explicit keys so `noteGroups`, `openMidi`, `keySpelling`, `shadedFrets`, `chords`, `companions` and
    /// `homeSlots` (transient render artifacts) are **excluded** from the encoded shape — no persisted-blob
    /// change, no migration. Every other field codes and decodes exactly as the synthesized conformance did
    /// before; the transients decode to their `nil` default.
    private enum CodingKeys: String, CodingKey {
        case version, notesPerBeat, notes, stringCount, rootPitchClass, lengths
    }

    /// Guitar standard open MIDI, highest-first — the default tuning labels resolve against when
    /// `openMidi` is unset. Byte-identical (mod 12) to `GuitarScale.openPitchClass`, so a guitar board is
    /// unchanged; equals `Instrument.guitar.engineOpenMidi` / `CAGEDShape.openMidi`.
    static let guitarOpenMidi = [64, 59, 55, 50, 45, 40]

    /// The tuning this drill's labels resolve against — its stamped `openMidi`, or guitar standard.
    var resolvedOpenMidi: [Int] { openMidi ?? Self.guitarOpenMidi }

    /// How a note name on this board is spelled: the key's answer when the drill has one, else the
    /// caller's preference (ADR 0123). The renderer passes what Settings holds; a pure caller passes
    /// nothing and gets the sharp default.
    func spelling(preference: NoteSpelling = .default) -> NoteSpelling { keySpelling ?? preference }

    /// The pitch class (0…11) a note sounds on this drill's tuning — the tuning-aware replacement for the
    /// guitar-hardcoded `GuitarScale.pitchClass(string:fret:)` the renderer used, so bass note names,
    /// intervals and root rings land on the right notes (ADR 0116 S5). Guitar resolves identically.
    func pitchClass(of note: FretNote) -> Int {
        let open = resolvedOpenMidi
        guard !open.isEmpty else { return ((note.fret % 12) + 12) % 12 }
        let index = min(max(0, note.string), open.count - 1)
        return (((open[index] + note.fret) % 12) + 12) % 12
    }
}

// MARK: - Pure note-timing math (T5 — SwiftUI-free, unit-tested; mirrors StrumPattern)

extension FretboardDrill {
    /// Number of notes (including rests) in one cycle.
    var noteCount: Int { notes.count }

    /// Length of one cycle in beats — `noteCount / notesPerBeat`. An eight-note eighths run is four
    /// beats (one 4/4 bar). A run with a length per note (ADR 0341) is as long as its lengths add up to.
    var lengthInBeats: Double {
        if let lengths = unevenLengths { return Double(lengths.reduce(0, +)) / Double(NoteLength.twelfthsPerBeat) }
        return noteCount > 0 ? Double(noteCount) / Double(max(1, notesPerBeat)) : 0
    }

    /// The beat offset (from the start of the cycle) at which a note begins. Past the cycle it counts on
    /// through the next pass, as the even grid always has.
    func beatOffset(ofNote index: Int) -> Double {
        guard let lengths = unevenLengths else { return Double(index) / Double(max(1, notesPerBeat)) }
        let total = lengths.reduce(0, +)
        let passes = index >= 0 ? index / lengths.count : -((lengths.count - 1 - index) / lengths.count)
        let within = index - passes * lengths.count
        return Double(passes * total + lengths.prefix(within).reduce(0, +)) / Double(NoteLength.twelfthsPerBeat)
    }

    /// Which note index is sounding at a continuous beat position — beats elapsed since the run's
    /// beat anchor. The cycle **wraps**: position `lengthInBeats` returns to note 0. A negative
    /// position (the count-in, before beat 0) and an empty drill both return `nil` — nothing lit.
    /// Pure and total, so it is exhaustively unit-tested and the view only draws its result. A run with a
    /// length per note (ADR 0341) walks its lengths; an even run keeps the grid arithmetic it always had.
    func activeNoteIndex(atBeat beatPosition: Double) -> Int? {
        guard noteCount > 0, beatPosition >= 0, beatPosition.isFinite else { return nil }
        if let lengths = unevenLengths { return Self.slot(atBeat: beatPosition, lengths: lengths) }
        let absolute = Int((beatPosition * Double(max(1, notesPerBeat))).rounded(.down))
        return absolute % noteCount
    }

    /// The note at an index, wrapping. `nil` for a rest slot, an out-of-range index on an empty
    /// drill, or a wrapped hit on a rest. Safe for any index.
    func note(at index: Int) -> FretNote? {
        guard noteCount > 0 else { return nil }
        let wrapped = ((index % noteCount) + noteCount) % noteCount
        return notes[wrapped]
    }

    /// Every note sounding in a slot: its own, then its companions (ADR 0313 D8). Empty for a rest and for
    /// an index outside the cycle.
    func sounding(at index: Int) -> [FretNote] {
        guard notes.indices.contains(index), let note = notes[index] else { return [] }
        guard let companions, companions.indices.contains(index) else { return [note] }
        return [note] + companions[index]
    }

    /// Whether the board lights a slot's notes together (a Triads run played Together), so a move between
    /// slots isn't one finger's jump.
    var playsTogether: Bool { companions?.contains { !$0.isEmpty } ?? false }

    /// Each **distinct board position** the run touches, in first-played order, paired with every slot
    /// index that plays it.
    ///
    /// The renderer plots *positions*, not *events*: a run can sound the same fret many times over, and
    /// drawing one translucent dot per played slot stacked their alpha until a note the sequence hit
    /// four times read as solid white while one it hit twice read as greyed out — the "dots grey out
    /// when a sequence is picked" report (device repro 2026-07-28: A minor pentatonic, box layout,
    /// Straight vs Groups of 4). `SequencePattern.byGroup` emits each note up to four times, so the
    /// brightness was tracking *how often the rolling window happened to include a note*, which is not
    /// information anyone asked to see. Rests are skipped; the paired indices let the renderer keep the
    /// per-index concerns it still needs — which position is lit now, and ADR 0083 pass focus.
    ///
    /// A **companion** plays its slot as much as the slot's own note does (ADR 0313 D8), so its slots are
    /// paired with it too: a chord played Together lights, colours and focuses all three notes at once.
    ///
    /// **Keyed by string and fret alone** (`FretNote.position`), so how a note is played never splits a
    /// position in two: a fret hammered once and picked once, or bent once and played straight, is one dot
    /// (ADR 0336 D6). Until then a Legato drill could stack two dots on one fret. The walk's cues read the
    /// played note itself (`notes[activeIndex]`), so they keep its technique and bend.
    var plottedPositions: [(note: FretNote, indices: [Int])] {
        var order: [FretNote] = []
        var indicesByNote: [FretNote: [Int]] = [:]
        for index in notes.indices {
            for note in sounding(at: index).map(\.position) where indicesByNote[note]?.last != index {
                if indicesByNote[note] == nil { order.append(note) }
                indicesByNote[note, default: []].append(index)
            }
        }
        return order.map { ($0, indicesByNote[$0] ?? []) }
    }
}

// MARK: - Curated presets (T8 — common-practice drills, authored in-house)

extension FretboardDrill {
    /// The classic **spider walk / chromatic warm-up**: one finger per fret, 1-2-3-4 up the low E
    /// then the A string, in eighths over a 4/4 bar. Synchronises the fret and pick hands — the
    /// canonical warm-up, and the flagship that exercises the fretboard renderer (ADR 0065 build 2).
    /// Common-practice vocabulary (T8).
    static let spiderWalk: FretboardDrill = {
        let lowE = 5, aString = 4
        let notes: [FretNote?] = [
            FretNote(string: lowE, fret: 1), FretNote(string: lowE, fret: 2),
            FretNote(string: lowE, fret: 3), FretNote(string: lowE, fret: 4),
            FretNote(string: aString, fret: 1), FretNote(string: aString, fret: 2),
            FretNote(string: aString, fret: 3), FretNote(string: aString, fret: 4)
        ]
        return FretboardDrill(notesPerBeat: 2, notes: notes)
    }()

    /// A **blank canvas** — `bars` bars of rests at the given resolution, nothing placed. The starting
    /// point when a player switches a Scales drill to "draw your own" (the custom-scale canvas), so they
    /// build the run from an empty neck rather than editing a pre-filled warm-up.
    static func emptyBar(beatsPerBar: Int, notesPerBeat: Int = 1, bars: Int = 1,
                         stringCount: Int = 6, openMidi: [Int]? = nil) -> FretboardDrill {
        let count = max(1, beatsPerBar) * max(1, notesPerBeat) * max(1, bars)
        return FretboardDrill(notesPerBeat: notesPerBeat, notes: Array(repeating: nil, count: count),
                              stringCount: stringCount, openMidi: openMidi)
    }
}
