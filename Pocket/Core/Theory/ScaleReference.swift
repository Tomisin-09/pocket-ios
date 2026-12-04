import Foundation

/// A **scale as a pitch-class formula** — a pure reference used to *ghost* a scale's notes on the
/// custom-scale canvas (`FretboardDrillEditor`'s guide overlay), so a player can trace and tap a scale
/// they want to drill rather than hand-recall every note. Deliberately **not** a `GuitarScale`: it
/// carries only a name + interval formula (→ pitch classes), never a CAGED box, so it can express the
/// *symmetric* scales the box generator can't (whole tone — not a subset of a major scale, and with no
/// box family of its own; the diminished scales got one in ADR 0328) without touching the generative
/// scale engine at all.
///
/// SwiftUI/SwiftData-free so the catalog and its pitch-class math are unit-tested (the repo's
/// pure-logic rule). Informational only — a drawing aid, never a grade (ADR 0070).
struct ScaleReference: Identifiable, Equatable {
    /// Player-facing name, e.g. "Whole Tone", "Minor Pentatonic".
    let name: String
    /// Semitone offsets from the root over one octave — the scale's formula.
    let intervals: [Int]

    /// Stable identity for menus — names are unique across the catalog.
    var id: String { name }

    /// The pitch classes (0 = C … 11 = B) the scale sounds for a given root pitch class — the set the
    /// canvas ghosts.
    func pitchClasses(root: Int) -> Set<Int> {
        Set(intervals.map { (((root + $0) % 12) + 12) % 12 })
    }
}

extension ScaleReference {
    /// The **symmetric** scales the generator has no box for, ghosted as a pitch-class formula like any
    /// other scale. Whole tone repeats every whole step. The two diminished scales were here too until
    /// ADR 0328 gave the generator a box for them (D9); they now come in through `GuitarScale` below.
    static let symmetric: [ScaleReference] = [
        .init(name: "Whole Tone", intervals: [0, 2, 4, 6, 8, 10])
    ]

    /// The full **scale** guide catalog: every `GuitarScale` (reusing its own formula, so the two never
    /// drift) **plus** the symmetric scales the generator can't produce. The symmetric ones lead —
    /// they're the reason a player reaches for the canvas — then the familiar diatonic/pentatonic
    /// references. Ghosted on the Scales (and run-family) "draw your own" canvas.
    static let all: [ScaleReference] =
        symmetric + GuitarScale.allCases.map { ScaleReference(name: $0.displayName, intervals: $0.intervals) }

    /// The **arpeggio** guide catalog — the chord-tone shapes ghosted on the Arpeggios "draw your own"
    /// canvas (ADR 0107). An arpeggio is just a chord-tone formula (R 3 5, optionally a 7th), so it
    /// ghosts onto the board like any scale — letting a player trace the *chord tones* themselves rather
    /// than a parent scale. Reuses `ArpeggioQuality`'s own interval formula, so the two never drift.
    static let arpeggios: [ScaleReference] =
        ArpeggioQuality.allCases.map { ScaleReference(name: $0.displayName, intervals: $0.intervals) }

    /// Whether a guide catalog is the arpeggios' (ADR 0337): what its sheet calls its list, and which of the
    /// two remembered guides it opens on.
    static func isArpeggios(_ catalog: [ScaleReference]) -> Bool {
        !catalog.isEmpty && catalog.allSatisfy { arpeggios.contains($0) }
    }
}
