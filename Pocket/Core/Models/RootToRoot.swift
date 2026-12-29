import Foundation

/// **Whether a run on a box goes root to root** (ADR 0421): from the box's lowest root to its highest, or over the
/// whole box, which turns round on whatever its highest note is. A natural minor's famous box tops out on C, so a run
/// over all of it sounds like C major at the turn, and its upper octave runs from C to C.
///
/// Stored String-backed on `ScaleRun` and `ArpeggioRun` (ADR 0036) and decoded as `.never` when it's absent or unknown,
/// so a run saved before the choice existed plays exactly as it did (ADR 0189: an additive optional key, version 1).
enum RootToRoot: String, CaseIterable, Equatable {
    /// On where the box holds two octaves from root to root, as every scale's most common box does: that leaves a note
    /// or two off its ends. Off where it holds one, which would leave out half the box. It's how a new run starts,
    /// until the player says.
    case whereItHoldsTwo
    case always, never

    init(storage: String?) {
        self = storage.flatMap(RootToRoot.init(rawValue:)) ?? .never
    }

    /// As it's kept: nothing for `.never`, so such a run encodes as it did before the choice existed.
    var storage: String? { self == .never ? nil : rawValue }

    /// Whether a run on `box` goes root to root.
    func applies(to box: [FretNote], root: Int) -> Bool {
        switch self {
        case .always: true
        case .never: false
        case .whereItHoldsTwo: CAGEDShape.octavesRootToRoot(in: box, root: root) > 1
        }
    }
}

/// What a scale's run and an arpeggio's share here: a box, and the choice.
protocol BoxRun {
    var rootPitchClass: Int { get }
    var boxNotes: [FretNote] { get }
    /// The run going up, as it's played.
    var ascendingNotes: [FretNote] { get }
    var roundTrip: Bool { get }
    var keySpelling: NoteSpelling? { get }
    var rootToRoot: RootToRoot { get }
    /// Whether it plays its box: a scale's other layouts are patterns of their own.
    var isOnItsBox: Bool { get }
}

extension BoxRun {
    /// Whether it goes from the box's lowest root to its highest.
    var playsRootToRoot: Bool { isOnItsBox && rootToRoot.applies(to: boxNotes, root: rootPitchClass) }

    /// Whether there are octaves to choose: not off a box, nor root to root in one that holds a single octave.
    var hasOctavesToChoose: Bool {
        isOnItsBox && !(playsRootToRoot && CAGEDShape.octavesRootToRoot(in: boxNotes, root: rootPitchClass) < 2)
    }

    /// For the closed *Advanced* row, which says only what differs from how a new run on this box would be.
    var rootToRootSummary: String? {
        guard isOnItsBox else { return nil }
        let isUsual = playsRootToRoot == RootToRoot.whereItHoldsTwo.applies(to: boxNotes, root: rootPitchClass)
        return isUsual ? nil : (playsRootToRoot ? "Root to root" : "Whole shape")
    }

    /// Under the editors' switch, the notes the run goes between: "Two octaves, A up to A and back." with it on, "A up
    /// to C and back." with it off. `preference` names the notes of a key that has no way of its own (ADR 0123).
    func rootToRootLine(preference: NoteSpelling) -> String {
        let notes = ascendingNotes, spelling = keySpelling ?? preference
        guard let first = notes.first.map(CAGEDShape.midi), let last = notes.last.map(CAGEDShape.midi) else {
            return ""
        }
        let ends = "\(spelling.name(pitchClass: first % 12)) up to \(spelling.name(pitchClass: last % 12))"
            + (roundTrip ? " and back." : ".")
        guard playsRootToRoot else { return ends }
        return "\(last - first > 12 ? "Two octaves" : "One octave"), \(ends)"
            + (hasOctavesToChoose ? "" : " It's all this shape holds.")
    }
}
