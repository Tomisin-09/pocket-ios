import Foundation

/// An **arpeggio quality** in the first-party library (ADR 0065 build 2, Slice 3). Like `GuitarScale`
/// it is just an **interval formula** — the chord tones as semitones from the root — plus the
/// *relative major* whose CAGED boxes it borrows (chosen so every chord tone is diatonic to that
/// major, and the shape falls out of the shared generator for free). Common-practice vocabulary
/// authored in-house (T8); String-backed on the payload (ADR 0036) with an unknown-value fallback.
enum ArpeggioQuality: String, CaseIterable, Identifiable, Codable {
    case major
    case minor
    case majorSeventh
    case minorSeventh
    case dominantSeventh
    // ADR 0328 D6: the chords of harmonic minor, melodic minor and the diminished scale, each on one box.
    case minorMajorSeventh
    case halfDiminished
    case dominantSeventhFlatFive
    case dominantSeventhSharpFive
    case diminishedSeventh
    case dominantSeventhFlatNine
    case dominantSeventhSharpNine

    var id: String { rawValue }

    /// Forgiving decode — an unrecognised stored quality falls back to the minor seventh (the
    /// workhorse), mirroring the scale/template fallbacks.
    init(storage raw: String) { self = ArpeggioQuality(rawValue: raw) ?? .minorSeventh }

    var displayName: String {
        switch self {
        case .major: return "Major"
        case .minor: return "Minor"
        case .majorSeventh: return "Major 7"
        case .minorSeventh: return "Minor 7"
        case .dominantSeventh: return "Dominant 7"
        case .minorMajorSeventh: return "Minor-major 7"
        case .halfDiminished: return "Half-diminished 7"
        case .dominantSeventhFlatFive: return "Dominant 7♭5"
        case .dominantSeventhSharpFive: return "Dominant 7♯5"
        case .diminishedSeventh: return "Diminished 7"
        case .dominantSeventhFlatNine: return "Dominant 7♭9"
        case .dominantSeventhSharpNine: return "Dominant 7♯9"
        }
    }

    /// The chord tones as semitones from the root — the arpeggio's formula. Within one octave, because a
    /// box is filtered by the interval above the nearest root below: a 9th is written as its 2nd.
    var intervals: [Int] {
        switch self {
        case .major: return [0, 4, 7]              // R 3 5
        case .minor: return [0, 3, 7]              // R ♭3 5
        case .majorSeventh: return [0, 4, 7, 11]   // R 3 5 7
        case .minorSeventh: return [0, 3, 7, 10]   // R ♭3 5 ♭7
        case .dominantSeventh: return [0, 4, 7, 10] // R 3 5 ♭7
        case .minorMajorSeventh: return [0, 3, 7, 11]         // R ♭3 5 7
        case .halfDiminished: return [0, 3, 6, 10]            // R ♭3 ♭5 ♭7
        case .dominantSeventhFlatFive: return [0, 4, 6, 10]   // R 3 ♭5 ♭7
        case .dominantSeventhSharpFive: return [0, 4, 8, 10]  // R 3 ♯5 ♭7
        case .diminishedSeventh: return [0, 3, 6, 9]          // R ♭3 ♭5 𝄫7
        case .dominantSeventhFlatNine: return [0, 1, 4, 7, 10]  // R ♭9 3 5 ♭7
        case .dominantSeventhSharpNine: return [0, 3, 4, 7, 10] // R ♯9 3 5 ♭7
        }
    }

    /// The chord tones as a degree set — what a CAGED box is filtered to.
    var degrees: Set<Int> { Set(intervals) }

    /// Where the arpeggio's five boxes come from (ADR 0328 D1, D6). The chords inside a major scale borrow
    /// its CAGED box, chosen so every chord tone is diatonic to that major: a major-third chord is its own
    /// major (0); a minor-third chord sits a minor third below its relative major (3); a dominant seventh
    /// belongs to the major a fourth up — it is that key's V7 (5); a half-diminished is the major's 7th
    /// chord, a semitone below it (1), the ii of the minor key. The rest take one parent each: the
    /// minor-major 7 is melodic minor's tonic chord; the 7♭5 and 7♯5 sit in the altered scale, melodic
    /// minor a semitone up; the diminished 7, 7♭9 and 7♯9 are all in the diminished window.
    var boxSource: BoxSource {
        switch self {
        case .major, .majorSeventh: return .major(0)
        case .minor, .minorSeventh: return .major(3)
        case .dominantSeventh: return .major(5)
        case .halfDiminished: return .major(1)
        case .minorMajorSeventh: return BoxSource(family: .melodicMinor, semitones: 0)
        case .dominantSeventhFlatFive, .dominantSeventhSharpFive:
            return BoxSource(family: .melodicMinor, semitones: 1)
        case .diminishedSeventh, .dominantSeventhFlatNine, .dominantSeventhSharpNine:
            return BoxSource(family: .diminished, semitones: 0)
        }
    }

    /// Semitones from the root up to the major key that spells the arpeggio (ADR 0123, ADR 0328 D7).
    var relativeMajorSemitones: Int { boxSource.majorKeySemitones }

    /// Whether the chord's 3rd is minor — what a triad run carries over as its key (ADR 0328 D10). The
    /// 7♯9's ♯9 is enharmonically a minor 3rd, but it sits above a major 3rd, so it isn't.
    var hasMinorThird: Bool {
        switch self {
        case .minor, .minorSeventh, .minorMajorSeventh, .halfDiminished, .diminishedSeventh: return true
        case .major, .majorSeventh, .dominantSeventh, .dominantSeventhFlatFive, .dominantSeventhSharpFive,
             .dominantSeventhFlatNine, .dominantSeventhSharpNine: return false
        }
    }

    /// The sections the arpeggio picker lists qualities under (ADR 0328 D8). Display only.
    static let pickerSections: [PickerSection<ArpeggioQuality>] = [
        PickerSection("Triads and sevenths", [.major, .minor, .majorSeventh, .minorSeventh, .dominantSeventh]),
        PickerSection("Altered and diminished",
                      [.minorMajorSeventh, .halfDiminished, .diminishedSeventh, .dominantSeventhFlatFive,
                       .dominantSeventhSharpFive, .dominantSeventhFlatNine, .dominantSeventhSharpNine])
    ]
}

/// A **generated arpeggio run** (ADR 0065 build 2, Slice 3) — the arpeggio sibling of `ScaleRun`,
/// declared by *picking* a **quality**, a **root**, a **position** (one of the five CAGED boxes), and
/// **octaves**. Generation places the position's `CAGEDShape` in the key and filters it to the chord
/// tones, so every shape is a real CAGED arpeggio box, correct by construction. Optionally runs **up
/// and back**. Stored as the recipe inside the versioned `FretboardContent` payload (T4); the
/// generation is pure and unit-tested (T5).
struct ArpeggioRun: Codable, Equatable, SequencedRun {
    /// The schema version this build writes (T4).
    static let currentVersion = 1

    var version: Int
    /// The quality, String-backed for forward-compatible decode (ADR 0036) — read via `quality`.
    var qualityRaw: String
    /// The tonic's pitch class (0 = C … 11 = B).
    var rootPitchClass: Int
    /// Which position up the neck (1 … 5 CAGED boxes) — clamped in range.
    var position: Int
    /// How many octaves the run climbs (1 or 2) — capped so a run stays phone-sized.
    var octaves: Int
    /// Whether the run descends back after the ascent.
    var roundTrip: Bool
    /// Evenly-spaced notes per beat — **quarters by default**, so a new run states the plainest
    /// rhythm and the player raises it deliberately. Clamped to at least 1.
    var notesPerBeat: Int
    /// Whether the run begins on the box's **lowest root** — the tonic the arpeggio is named for —
    /// rather than on whichever chord tone sits lowest in the box (2026-07-28). Stored on the recipe and
    /// never read at render time, with split defaults: `true` for a run created now, decode-defaulting
    /// to `false` so nothing already saved reorders itself. Mirrors `ScaleRun.startsFromLowestRoot`.
    var startsFromLowestRoot: Bool
    /// **Which octave a one-octave box plays** (ADR 0338), String-backed (ADR 0036) — read via
    /// `oneOctave`. Mirrors `ScaleRun.oneOctaveRaw`: decode-defaulting to the lower, kept at two octaves.
    var oneOctaveRaw: String
    /// **How the run comes round** (ADR 0367 D1), String-backed (ADR 0036) and read through `repeats`.
    /// Absent unless the run rests, so a run that goes straight on encodes as it always did (D9).
    private(set) var repeatsRaw: String?
    /// **Whether it goes root to root** (ADR 0421). Mirrors `ScaleRun.rootToRootRaw`: absent for one that never does.
    private(set) var rootToRootRaw: String?
    /// **How the run is sequenced** (ADR 0428), String-backed (ADR 0036) and read through `chosenSequence`. Absent
    /// for one that's straight, as is every arpeggio saved before it had a sequence.
    private(set) var sequenceRaw: String?

    /// The decoded quality — unknown raw falls back to the minor seventh.
    var quality: ArpeggioQuality { ArpeggioQuality(storage: qualityRaw) }

    /// The decoded octave choice — unknown raw falls back to the lower (ADR 0338).
    var oneOctave: BoxOctave { BoxOctave(storage: oneOctaveRaw) }

    /// Whether a guitar run plays the box's **upper** octave: one octave, Upper chosen (ADR 0338). A bass
    /// arpeggio always plays its two-octave box, so it plays neither.
    var playsUpperOctave: Bool { octaves == 1 && oneOctave == .upper }

    /// Straight on, or a rest before the run repeats (ADR 0367). No value, or one this build doesn't
    /// know, reads as straight on (D3).
    var repeats: RunRepeats {
        get { RunRepeats(storage: repeatsRaw) }
        set { repeatsRaw = newValue.storage }
    }

    /// Root to root, over the whole box, or as the box decides (ADR 0421).
    var rootToRoot: RootToRoot {
        get { RootToRoot(storage: rootToRootRaw) }
        set { rootToRootRaw = newValue.storage }
    }

    /// The sequence chosen. No value, or one this build doesn't know, is straight. What plays is `playedSequence`.
    var chosenSequence: SequencePattern { SequencePattern(storage: sequenceRaw) }

    init(quality: ArpeggioQuality,
         rootPitchClass: Int,
         position: Int = 1,
         octaves: Int = 2,
         roundTrip: Bool = true,
         notesPerBeat: Int = 1,
         sequence: SequencePattern = .straight,
         startsFromLowestRoot: Bool = true,
         oneOctave: BoxOctave = .lower,
         repeats: RunRepeats = .straightOn,
         rootToRoot: RootToRoot = .whereItHoldsTwo,
         version: Int = ArpeggioRun.currentVersion) {
        self.version = version
        self.oneOctaveRaw = oneOctave.rawValue
        self.repeatsRaw = repeats.storage
        self.rootToRootRaw = rootToRoot.storage
        self.sequenceRaw = sequence.storage
        self.qualityRaw = quality.rawValue
        self.rootPitchClass = (((rootPitchClass % 12) + 12) % 12)
        self.position = min(max(1, position), CAGEDShape.allCases.count)
        self.octaves = min(2, max(1, octaves))
        self.roundTrip = roundTrip
        self.notesPerBeat = max(1, notesPerBeat)
        self.startsFromLowestRoot = startsFromLowestRoot
    }

    private enum CodingKeys: String, CodingKey {
        case version, qualityRaw, rootPitchClass, position, octaves, roundTrip, notesPerBeat
        case startsFromLowestRoot, oneOctaveRaw
        case repeatsRaw = "repeats"
        case rootToRootRaw = "rootToRoot"
        case sequenceRaw = "sequence"
    }

    /// Custom decode so `startsFromLowestRoot` defaults when absent (T4 — decode-time default, no store
    /// migration); an older blob missing it plays in exactly the order it always did.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        version = try container.decode(Int.self, forKey: .version)
        qualityRaw = try container.decode(String.self, forKey: .qualityRaw)
        rootPitchClass = (((try container.decode(Int.self, forKey: .rootPitchClass) % 12) + 12) % 12)
        position = min(max(1, try container.decode(Int.self, forKey: .position)), CAGEDShape.allCases.count)
        octaves = min(2, max(1, try container.decode(Int.self, forKey: .octaves)))
        roundTrip = try container.decode(Bool.self, forKey: .roundTrip)
        notesPerBeat = max(1, try container.decode(Int.self, forKey: .notesPerBeat))
        startsFromLowestRoot = try container.decodeIfPresent(Bool.self, forKey: .startsFromLowestRoot) ?? false
        oneOctaveRaw = try container.decodeIfPresent(String.self, forKey: .oneOctaveRaw) ?? BoxOctave.lower.rawValue
        // Tolerant: a value of any kind this build can't read leaves the run going straight on (ADR 0367 D9).
        repeatsRaw = (try? container.decodeIfPresent(String.self, forKey: .repeatsRaw)) ?? nil
        rootToRootRaw = (try? container.decodeIfPresent(String.self, forKey: .rootToRootRaw)) ?? nil
        sequenceRaw = (try? container.decodeIfPresent(String.self, forKey: .sequenceRaw)) ?? nil
    }
}

// MARK: - Naming (pure)

extension ArpeggioRun {
    /// The tonic's note name, **spelled by the arpeggio's own key** (ADR 0123), e.g. "A", or "B♭" —
    /// never "A♯" — for a run rooted there. Like a scale run, an arpeggio is a tonal centre, so the
    /// key answers and the user's accidental preference is not consulted.
    var rootName: String { (keySpelling ?? .default).name(pitchClass: rootPitchClass) }

    /// The spelling this run's key implies (ADR 0123), or `nil` at the C and F♯/G♭ positions the
    /// circle leaves open, where the accidental preference takes over.
    var keySpelling: NoteSpelling? { NoteSpelling.forArpeggio(quality, root: rootPitchClass) }

    /// The full run title, e.g. "A Minor 7".
    var title: String { "\(rootName) \(quality.displayName)" }

    /// The number of CAGED positions offered — always the five boxes.
    var positionCount: Int { CAGEDShape.allCases.count }

    /// The lowest fret the current position's box occupies — shown as "Anchored at fret N". Reads the
    /// whole box, so "start from the lowest root" moves where the run *begins* without relabelling where
    /// the hand *sits*.
    var anchorFret: Int { boxNotes.map(\.fret).min() ?? 1 }

    /// The player-facing name for the current position — the box's **root anchor** (ADR 0091), "root on
    /// low E · fret 5", where the hand goes, in place of a CAGED letter or box number.
    var positionLabel: String { rootAnchor }

    /// The CAGED reference letter for the current position (E/D/C/A/G). Demoted to a secondary caption
    /// (ADR 0091): it's the letter of the box in the *relative-major* key, not the letter a player names
    /// relative to the tonic — kept for CAGED readers, but no longer the primary position label.
    var shapeLetter: String { CAGEDShape(clampedPosition: position).shapeLetter }

    /// A plain-language location for the current box (ADR 0091), e.g. "root on low E · fret 5" — where
    /// the box's lowest root note actually sits, shown under the box number in place of the CAGED letter.
    var rootAnchor: String { CAGEDShape.rootAnchor(in: boxNotes, root: rootPitchClass) }

    /// The flagship box for this quality/key — the root-position 6th-string box a player learns first
    /// (ADR 0091), computed per quality so it tracks the famous box whatever the CAGED offset.
    var flagshipPosition: Int {
        CAGEDShape.flagshipPosition(root: rootPitchClass, source: quality.boxSource, degrees: quality.degrees)
    }

    /// Whether the current position is the flagship **most-common** box — drives the "Most common" badge.
    var isMostCommon: Bool { position == flagshipPosition }

    /// This run on its most common shape, where the editor opens another chord or root (ADR 0429).
    var onItsMostCommonShape: ArpeggioRun {
        var run = self
        run.position = flagshipPosition
        return run
    }
}

// MARK: - Generation (pure — shared CAGED box, filtered to the chord tones)

extension ArpeggioRun {
    /// The chosen CAGED box, placed in this run's key and filtered to the chord tones.
    var boxNotes: [FretNote] {
        CAGEDShape.filteredBox(position: position, root: rootPitchClass,
                               source: quality.boxSource, degrees: quality.degrees)
    }

    /// The ascending run: the full box for two octaves, or its lower octave for one — begun on the box's
    /// lowest root when the run asks for it. Aligned *before* the octave trim, so a one-octave run spans a
    /// true root-to-root octave instead of a partial one above a dropped low chord tone. **The upper
    /// octave** (ADR 0338) is measured down from the box's highest note, so it doesn't align, unless the run
    /// goes root to root and that note is a root (ADR 0421).
    var ascendingNotes: [FretNote] {
        let placed = playsRootToRoot ? CAGEDShape.rootToRoot(boxNotes, root: rootPitchClass)
            : appliesLowestRootStart ? CAGEDShape.startingAtLowestRoot(boxNotes, root: rootPitchClass)
            : boxNotes
        return CAGEDShape.trimmed(placed, toOctaves: octaves, keeping: oneOctave)
    }

    /// Whether the run begins on the box's lowest root: asked for, and not under Upper, which the editor
    /// hides the toggle for (ADR 0338), nor root to root, which starts there anyway (ADR 0421).
    var appliesLowestRootStart: Bool { startsFromLowestRoot && !playsUpperOctave && !playsRootToRoot }

    /// An arpeggio is always on its box: it has no other layout.
    var isOnItsBox: Bool { true }

    var intervals: [Int] { quality.intervals }

    func notesGoingUp(on instrument: Instrument) -> [FretNote] {
        instrument == .guitar ? ascendingNotes : bassBoxNotes(openMidi: instrument.engineOpenMidi)
    }

    /// One cycle of notes: the ascending run in the order of its sequence (ADR 0428), then (when `roundTrip`)
    /// the way back down, as a scale's (`ScaleRun.sequenceWithGroups`).
    var sequence: [FretNote] {
        let goingUp = ascendingNotes
        return cycle(count: goingUp.count).map { goingUp[$0] }
    }

    /// Expand into the evenly-gridded `FretboardDrill` the board plays. Carries the `rootPitchClass`
    /// so the renderer can light the tonic notes wherever they fall in the run. A run that rests ends in
    /// rest slots to the bar line of `beatsPerBar` (ADR 0367 D1); this guitar overload defaults to 4/4.
    func expanded(beatsPerBar: Int = 4) -> FretboardDrill {
        FretboardDrill(notesPerBeat: notesPerBeat,
                       notes: sequence.map { Optional($0) },
                       stringCount: 6,
                       rootPitchClass: rootPitchClass,
                       keySpelling: keySpelling)
            .comingHome(resting: homing.sequence.count)
            .resting(repeats, beatsPerBar: beatsPerBar)
    }

    /// As `ScaleRun.homing`.
    var homing: ArpeggioRun {
        var run = self
        if !run.repeats.rests { run.repeats = .onBeatOne }
        return run
    }
}

// MARK: - Curated default (T8)

extension ArpeggioRun {
    /// The starter arpeggio a freshly-created Arpeggios drill opens on — **A minor 7**, two octaves, on
    /// its **flagship box**: the root-position box with the root on the low E (ADR 0091), so a new drill
    /// opens on the shape a player anchors to first.
    static let aMinorSeventh = ArpeggioRun(
        quality: .minorSeventh, rootPitchClass: 9,
        position: CAGEDShape.flagshipPosition(
            root: 9,
            source: ArpeggioQuality.minorSeventh.boxSource,
            degrees: ArpeggioQuality.minorSeventh.degrees),
        octaves: 2)

    /// The starter arpeggio a freshly-created **bass** Arpeggios drill opens on (ADR 0116) — **E minor 7**,
    /// opening on the open low-E string. Instrument-agnostic recipe; instrument lives on the `Exercise`.
    static let eMinorSeventhBass = ArpeggioRun(quality: .minorSeventh, rootPitchClass: 4, octaves: 2)
}
