import Foundation

/// Draw your own's **guide** on the shared neck (ADR 0107, kept as it is by ADR 0336 D1): every note of a
/// scale or arpeggio across the whole neck, its root marked. A tracing aid only; nothing snaps. Pure, so the
/// rule for which spot is which is one line rather than one per view.
struct NeckGuide: Equatable, Sendable {
    /// The pitch classes (0…11) the guide shows.
    let pitchClasses: Set<Int>
    /// The root's pitch class.
    let root: Int

    enum Mark: Equatable, Sendable {
        case tone, root
    }

    /// What the guide marks on a spot sounding `pitchClass`, or `nil` for a spot outside it.
    func mark(pitchClass: Int) -> Mark? {
        let pitchClass = ((pitchClass % 12) + 12) % 12
        guard pitchClasses.contains(pitchClass) else { return nil }
        return pitchClass == ((root % 12) + 12) % 12 ? .root : .tone
    }
}
