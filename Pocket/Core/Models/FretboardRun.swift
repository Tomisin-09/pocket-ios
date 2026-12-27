import Foundation

/// How the descent is built when a run comes **back** (ADR 0083 S9). Only meaningful when
/// `roundTrip` is on; a no-op otherwise. Additive optional field — an older blob decodes to
/// `.retrace`, so the shipped chromatic warm-up stays byte-identical.
enum ReturnStyle: String, Codable, CaseIterable, Identifiable {
    /// The strict palindrome: the ascent note-path reversed, so each string plays the finger pattern
    /// **backwards** on the way down — 4-3-2-1 for the chromatic default (today's, and the default).
    case retrace
    /// The ascending finger pattern **restated** per string while the strings are walked back
    /// high→low: each string plays the pattern as written, string order reversed.
    case restate

    var id: String { rawValue }

    /// Short spoken/label form.
    var label: String {
        switch self {
        case .retrace: return "Retrace"
        case .restate: return "Restate"
        }
    }

    /// A one-line explanation for the editor, spelled in the run's **own** finger pattern. These
    /// captions used to hard-code "4-3-2-1" and "1-2-3-4" — the chromatic default's reading, and true
    /// of every run only for as long as a pattern was forced to start on finger 1. Now that any
    /// pattern is authorable, a caption that names the wrong fingers is worse than none.
    func caption(fingers: [Int]) -> String {
        guard !fingers.isEmpty else {
            switch self {
            case .retrace: return "Reverse the path coming down."
            case .restate: return "Restate the pattern, strings reversed."
            }
        }
        let ascending = fingers.map(String.init).joined(separator: "-")
        let descending = fingers.reversed().map(String.init).joined(separator: "-")
        switch self {
        case .retrace: return "Reverse the path — each string \(descending) coming down."
        case .restate: return "Restate the pattern — each string \(ascending), strings reversed."
        }
    }
}

/// A **generated fretboard run** (ADR 0065 build 2, generative authoring) — the recipe behind a
/// warm-up / picking / legato drill, declared as a *shape* rather than placed note-by-note. The
/// player authors four small things — a **finger pattern** (e.g. 1-3-2-4), the **base fret** it
/// anchors to, the **string span** it travels, and whether it comes **back** — and this expands
/// them into the evenly-gridded `FretboardDrill` the board renders. Change the span from "low E → A"
/// to "A → e" and the whole run re-generates; nothing is moved by hand.
///
/// **Position-shifting (ADR 0083).** A run may shift its anchor fret mid-sequence, on two additive
/// axes that both default to today's static behaviour: a **horizontal climb** (`fretShiftPerPass`
/// over `passCount` passes — the whole neck-climbing run becomes one wrapping cycle) and a
/// **vertical diagonal** (`fretShiftPerString` — the pattern lands higher/lower per string). A
/// same-string seam between passes is articulated as a `.slide`; a diagonal that crosses to a new
/// string is an ordinary repositioned note, not a slide (S2).
///
/// Stored as the recipe (not the expanded notes) so a drill stays semantically editable on reopen,
/// and carried inside the versioned `FretboardContent` payload (T4 — in-band `version`, decode-time
/// upgrade, no store migration). The expansion is **pure timing/geometry math**, SwiftUI-free and
/// unit-tested (T5); the editor and run screen only skin the result.
struct FretboardRun: Codable, Equatable {
    /// The schema version this build writes. Bump when the encoded shape changes and add a
    /// decode-time upgrade rather than a store migration (T4).
    static let currentVersion = 1

    /// The highest fret a real neck reaches — generation clamps every note to it (S10).
    static let maxFret = 24

    /// The most passes the editor offers regardless of neck room — keeps a wrapping cycle sane.
    static let passCountUICap = 8

    /// The version the blob was encoded at — for a future decode-time upgrade.
    var version: Int
    /// Finger numbers in playing order, laid on each string in turn — `[1, 3, 2, 4]` is the classic
    /// spider, `[4, 3, 2, 1]` a descending one. Finger 1 sits on `baseFret` and each higher finger is
    /// one fret up (a movable shape, so the same pattern slides anywhere on the neck) — an anchoring
    /// rule about *fingers*, not about which finger the run happens to start on. Empty means an empty
    /// run, which the editor allows as a transient state while a pattern is retyped; Create and Done
    /// refuse to ship one.
    var fingers: [Int]
    /// The fret finger 1 sits on — where the whole shape is anchored. Clamped to at least 1.
    var baseFret: Int
    /// The string the run starts on (0 = high e … 5 = low E). A run from a higher-numbered string to
    /// a lower one travels low→high, as a chromatic warm-up does.
    var fromString: Int
    /// The string the run ends on.
    var toString: Int
    /// Whether the run descends back after the ascent — the "up and back" of a warm-up.
    var roundTrip: Bool
    /// Evenly-spaced notes per beat — 1 = quarters (the default), 2 = eighths, 3 = triplets,
    /// 4 = sixteenths. Clamped to at least 1.
    var notesPerBeat: Int
    /// **Horizontal climb (S1):** frets the anchor moves up after each completed pass. `0` (default)
    /// keeps every pass at `baseFret` — today's behaviour.
    var fretShiftPerPass: Int
    /// How many stacked passes make up the one wrapping cycle (S1). `1` (default) is a single pass.
    var passCount: Int
    /// **Vertical diagonal (S1):** frets the anchor gains per string as the run crosses strings, so
    /// the pattern lands higher (or lower, if negative) on each successive string. `0` (default) lays
    /// the same fret on every string — today's behaviour.
    var fretShiftPerString: Int
    /// How the descent is built when `roundTrip` is on (S9). `.retrace` (default) preserves today's
    /// strict palindrome; `.restate` re-states the ascending pattern per string.
    var returnStyle: ReturnStyle
    /// **How the run comes round** (ADR 0367 D1), String-backed (ADR 0036) and read through `repeats`.
    /// Absent unless the run rests, so a run that goes straight on encodes as it always did (D9).
    private(set) var repeatsRaw: String?

    /// Straight on, or a rest before the run repeats (ADR 0367). No value, or one this build doesn't
    /// know, reads as straight on (D3).
    var repeats: RunRepeats {
        get { RunRepeats(storage: repeatsRaw) }
        set { repeatsRaw = newValue.storage }
    }

    init(fingers: [Int],
         baseFret: Int,
         fromString: Int,
         toString: Int,
         roundTrip: Bool = true,
         notesPerBeat: Int = 1,
         fretShiftPerPass: Int = 0,
         passCount: Int = 1,
         fretShiftPerString: Int = 0,
         returnStyle: ReturnStyle = .retrace,
         repeats: RunRepeats = .straightOn,
         version: Int = FretboardRun.currentVersion) {
        self.version = version
        self.fingers = fingers
        self.baseFret = max(1, baseFret)
        self.fromString = fromString
        self.toString = toString
        self.roundTrip = roundTrip
        self.notesPerBeat = max(1, notesPerBeat)
        self.fretShiftPerPass = fretShiftPerPass
        self.passCount = max(1, passCount)
        self.fretShiftPerString = fretShiftPerString
        self.returnStyle = returnStyle
        self.repeatsRaw = repeats.storage
    }

    private enum CodingKeys: String, CodingKey {
        case version, fingers, baseFret, fromString, toString, roundTrip, notesPerBeat
        case fretShiftPerPass, passCount, fretShiftPerString, returnStyle
        case repeatsRaw = "repeats"
    }

    /// Custom decode so the ADR 0083 shift fields default when absent (T4 — decode-time default, no
    /// store migration); an older blob missing them reproduces today's run exactly.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        version = try container.decode(Int.self, forKey: .version)
        fingers = try container.decode([Int].self, forKey: .fingers)
        baseFret = max(1, try container.decode(Int.self, forKey: .baseFret))
        fromString = try container.decode(Int.self, forKey: .fromString)
        toString = try container.decode(Int.self, forKey: .toString)
        roundTrip = try container.decode(Bool.self, forKey: .roundTrip)
        notesPerBeat = max(1, try container.decode(Int.self, forKey: .notesPerBeat))
        fretShiftPerPass = try container.decodeIfPresent(Int.self, forKey: .fretShiftPerPass) ?? 0
        passCount = max(1, try container.decodeIfPresent(Int.self, forKey: .passCount) ?? 1)
        fretShiftPerString = try container.decodeIfPresent(Int.self, forKey: .fretShiftPerString) ?? 0
        returnStyle = try container.decodeIfPresent(ReturnStyle.self, forKey: .returnStyle) ?? .retrace
        // Tolerant: a value of any kind this build can't read leaves the run going straight on (ADR 0367 D9).
        repeatsRaw = (try? container.decodeIfPresent(String.self, forKey: .repeatsRaw)) ?? nil
    }
}

// MARK: - Expansion (pure — SwiftUI-free, unit-tested; the editor & renderer skin the result)

extension FretboardRun {
    /// The absolute fret a finger number lands on: finger 1 sits on `baseFret`, each higher finger
    /// one fret up. Never below 0 (an open string). The unshifted base anchor — the editor's finger
    /// chips read this; expansion uses per-pass / per-string anchors below.
    func fret(forFinger finger: Int) -> Int { clampFret(baseFret + finger - 1) }

    /// Clamp a fret to a real neck (S10): open strings stay valid at 0, nothing runs past the 24th.
    private func clampFret(_ fret: Int) -> Int { min(Self.maxFret, max(0, fret)) }

    /// The strings the run visits, in travel order, inclusive of both ends.
    private var stringPath: [Int] {
        let step = fromString <= toString ? 1 : -1
        return Array(stride(from: fromString, through: toString, by: step))
    }

    /// The ascending notes for one pass anchored at `anchor`, grouped **per string** in travel
    /// order — each successive string offset by `fretShiftPerString` (the diagonal, S1). Grouping is
    /// kept so `.restate` can re-emit whole strings on the descent.
    private func ascendingGroups(anchor: Int) -> [[FretNote]] {
        guard !fingers.isEmpty else { return [] }
        return stringPath.enumerated().map { step, string in
            let stringAnchor = anchor + step * fretShiftPerString
            return fingers.map { FretNote(string: string, fret: clampFret(stringAnchor + $0 - 1)) }
        }
    }

    /// One complete pass at `anchor` — the ascent, plus (when `roundTrip`) a descent built per
    /// `returnStyle` (S9). `.retrace` reverses the note-path (each string 4-3-2-1) omitting the
    /// shared peak and start; `.restate` re-states the ascending pattern per string walking the
    /// strings back, skipping the just-played peak string and de-duplicating the home note at the
    /// seam. Both keep the looping cycle from double-hitting a note.
    ///
    /// **`comesHome`** (ADR 0367 D2): the pass is the run's last and the run rests, so its way down ends on
    /// the note the pass started from, home before the rest. `.retrace` keeps the start it leaves off;
    /// `.restate` adds it after the last string, unless the pattern already ends there. A pass with no way
    /// down, one way or on a single string restated, is unchanged.
    private func pass(anchor: Int, comesHome: Bool = false) -> [FretNote] {
        let groups = ascendingGroups(anchor: anchor)
        let ascent = groups.flatMap { $0 }
        let homing: RunRepeats = comesHome ? repeats : .straightOn
        guard roundTrip else { return ascent }
        switch returnStyle {
        case .retrace:
            return ascent + homing.descentIndices(ascentCount: ascent.count).map { ascent[$0] }
        case .restate:
            // As `descentIndices` has it: two notes are enough to come home from, not to come back from.
            guard ascent.count > (homing.rests ? 1 : 2) else { return ascent }
            var descent = groups.dropLast().reversed().flatMap { $0 }   // skip the peak string
            if homing.rests {
                if let home = ascent.first, !descent.isEmpty, descent.last != home { descent.append(home) }
            } else if descent.last == ascent.first {
                descent.removeLast()                                    // de-dup the home note at the seam
            }
            return ascent + descent
        }
    }

    /// One full cycle of notes, each paired with the **pass index** that emitted it (ADR 0083 S2b —
    /// "pass focus"). A single-pass run (the default) is one `pass`, so every note is tagged `0` — one
    /// group, which the renderer reads as "no dimming." A climbing run (`passCount` > 1 with a non-zero
    /// `fretShiftPerPass`) stacks each pass anchored one climb higher and concatenates them into the one
    /// wrapping cycle, marking the first note of a pass a `.slide` when it walks the **same string** up
    /// from where the previous pass ended (S2); every note carries its own pass index so the board can
    /// focus the pass being played. The two arrays are the same length and index-aligned by
    /// construction.
    var sequenceWithPasses: (notes: [FretNote], passes: [Int]) {
        var cycle: [FretNote] = []
        var tags: [Int] = []
        let passes = max(1, passCount)
        for index in 0..<passes {
            // Only the last pass comes home before a rest (ADR 0367 D2); the passes before it climb on.
            var notes = pass(anchor: baseFret + index * fretShiftPerPass, comesHome: index == passes - 1)
            if index > 0, let previous = cycle.last, var first = notes.first,
               previous.string == first.string, previous.fret != first.fret {
                first.technique = .slide
                notes[0] = first
            }
            cycle += notes
            tags += Array(repeating: index, count: notes.count)
        }
        return (cycle, tags)
    }

    /// One full cycle of notes (the pass tags dropped) — the shape most callers and tests read.
    var sequence: [FretNote] { sequenceWithPasses.notes }

    /// Expand into the evenly-gridded `FretboardDrill` the board plays — one note per subdivision,
    /// wrapping at its own natural length. Carries the per-note **pass groups** so the renderer can focus
    /// the active pass (ADR 0083 S2b); a single-pass run tags one uniform group, so nothing dims.
    ///
    /// **A run that rests** (ADR 0367 D1) ends in rest slots up to the bar line of `beatsPerBar`, and a bar
    /// more after a bar's rest, so it no longer defines its phrase apart from the meter. Going straight on,
    /// it has no rests and the bar plays no part. The exercise's bar comes in through
    /// `expanded(instrument:beatsPerBar:)`; this guitar overload defaults to 4/4 for previews and tests.
    func expanded(beatsPerBar: Int = 4) -> FretboardDrill {
        let (notes, passes) = sequenceWithPasses
        var homing = self
        if !homing.repeats.rests { homing.repeats = .onBeatOne }
        return FretboardDrill(notesPerBeat: notesPerBeat,
                              notes: notes.map { Optional($0) },
                              stringCount: 6,
                              noteGroups: passes)
            // The last pass comes home to its own first note, as it does before a rest (ADR 0367 D2).
            .comingHome(from: passes.firstIndex(of: passes.last ?? 0) ?? 0, resting: homing.sequence.count)
            .resting(repeats, beatsPerBar: beatsPerBar)
    }

    /// The rendered drill for a given **instrument** (ADR 0116). A warm-up run is a pure finger pattern
    /// with no pitch math, so bass needs only two adjustments: clamp the string span into the four bass
    /// strings (a `low E → high e` guitar run becomes `low E → G` on bass) and draw the four-string board.
    /// Guitar routes to the guitar `expanded(beatsPerBar:)`, unchanged.
    func expanded(instrument: Instrument, beatsPerBar: Int) -> FretboardDrill {
        guard instrument != .guitar else { return expanded(beatsPerBar: beatsPerBar) }
        var drill = stringClamped(to: instrument.stringCount).expanded(beatsPerBar: beatsPerBar)
        drill.stringCount = instrument.stringCount
        drill.openMidi = instrument.engineOpenMidi
        return drill
    }

    /// The line under the editor's Repeats row (ADR 0367 D8): what the rest comes to on `instrument` in a
    /// bar of `beatsPerBar`. `nil` going straight on.
    func repeatsLine(instrument: Instrument, beatsPerBar: Int) -> String? {
        let played = instrument == .guitar ? self : stringClamped(to: instrument.stringCount)
        return repeats.line(afterSlots: played.sequence.count, notesPerBeat: notesPerBeat, beatsPerBar: beatsPerBar)
    }

    /// A copy of this run with its string span pulled into `stringCount` strings — a `low E → high e`
    /// guitar run becomes `low E → G` on a four-string bass (ADR 0116). Pure; the shared adjustment behind
    /// bass expansion and the editor's bass default.
    func stringClamped(to stringCount: Int) -> FretboardRun {
        let maxIndex = max(0, stringCount - 1)
        var clamped = self
        clamped.fromString = min(max(0, fromString), maxIndex)
        clamped.toString = min(max(0, toString), maxIndex)
        return clamped
    }

    /// The cap on `passCount` so the **top** pass still fits a real neck (S10): the highest finger of
    /// the last pass, including any per-string stagger, must land at or below `maxFret`. The editor
    /// uses this to refuse a pass that would fall off the board rather than silently clamp it.
    var maxPassCount: Int {
        // A climb that doesn't go up the neck can't run off the top; the editor caps its own UI max.
        guard fretShiftPerPass > 0, !fingers.isEmpty else { return Self.passCountUICap }
        let topFinger = fingers.max() ?? 1
        let stagger = max(0, (stringPath.count - 1) * max(0, fretShiftPerString))
        // baseFret + (n-1)*shift + stagger + topFinger-1 <= maxFret  ⇒  solve for n.
        let headroom = Self.maxFret - baseFret - stagger - (topFinger - 1)
        guard headroom >= 0 else { return 1 }
        return max(1, headroom / fretShiftPerPass + 1)
    }
}
