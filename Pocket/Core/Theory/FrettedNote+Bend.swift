import Foundation

/// **How a bend moves** (ADR 0288): bent up and held, bent up and let back down, bent before the pick, or
/// bent before it and let down. Two flags on the note, `releases` and `preBent`, make the four. A quarter step
/// is a fifth, a curl with neither flag (ADR 0420 D3). This reads them as one shape, so the tab, the words, the
/// glow and the drawing can't each decide differently.
///
/// Pure and SwiftUI-free (AGENTS.md), so every one of them is unit-tested.
extension FrettedNote {

    enum BendShape: Equatable, Sendable {
        /// Picked, then bent up: `7b9`.
        case bend
        /// Picked, bent up, then let back down to the fret: `7b9r7`.
        case bendAndRelease
        /// Bent up before it's picked, so it starts at the bent pitch: `7pb9`.
        case preBend
        /// Bent up before it's picked, then let down to the fret: `7pb9r7`.
        case preBendAndRelease
        /// Curled up a quarter step, short of the next fret: `7b¼`.
        case quarter
    }

    /// A bend's sizes, as the *Bend* row offers them.
    enum BendSize: CaseIterable, Equatable, Sendable {
        case unbent, quarter, half, whole, wholeAndHalf

        /// In semitones, which a quarter step has none of.
        var semitones: Int {
            switch self {
            case .unbent, .quarter: 0
            case .half: 1
            case .whole: 2
            case .wholeAndHalf: 3
            }
        }

        /// The size in a line of words: *bent a quarter step*. Empty for a note that isn't bent.
        var words: String {
            switch self {
            case .unbent: ""
            case .quarter: "a quarter step"
            case .half: "a half step"
            case .whole: "a whole step"
            case .wholeAndHalf: "a step and a half"
            }
        }
    }

    /// How far the note is bent.
    var bendSize: BendSize {
        if quarterBend, bend == 0 { return .quarter }
        return BendSize.allCases.first { $0 != .quarter && $0.semitones == bend } ?? .unbent
    }

    /// The bend's shape, or `nil` for a note that isn't bent.
    var bendShape: BendShape? {
        if bendSize == .quarter { return .quarter }
        guard bend > 0 else { return nil }
        switch (preBent, releases) {
        case (false, false): return .bend
        case (false, true): return .bendAndRelease
        case (true, false): return .preBend
        case (true, true): return .preBendAndRelease
        }
    }

    /// The fret the bend reaches: the bent pitch, as a fret on the same string. A quarter step reaches none, so
    /// it's the note's own.
    var bentFret: Int { fret + bend }

    /// Whether the note is still bent when the next comes: bent, never let down, and not slid off. It's what a release on
    /// the next tap lets down (ADR 0296 D4).
    var isHeldBent: Bool { bend > 0 && !releases && slideOff == nil }

    /// Set the bend's size. *None* takes its release and pre-bend with it, so a note with no bend never
    /// carries either, and two unbent notes on one fret are always equal. So does a quarter step, which is
    /// only ever curled up.
    mutating func changeBend(to size: BendSize) {
        bend = size.semitones
        quarterBend = size == .quarter
        if bend == 0 {
            releases = false
            preBent = false
        }
    }

    /// The bend as tab writes it after the fret: `b9`, `b9r7`, `pb9`, `pb9r7`, `b¼`, or `""` for none.
    var bendTab: String {
        if bendSize == .quarter { return "b¼" }
        guard bend > 0 else { return "" }
        return (preBent ? "pb" : "b") + "\(bentFret)" + (releases ? "r\(fret)" : "")
    }

    /// The bend in words, as the line over the strip and the By ear line say it: *bent a whole step*,
    /// *bent a whole step and released*, *pre-bent a half step*. `nil` for a note that isn't bent.
    var bendWords: String? {
        guard let shape = bendShape else { return nil }
        guard shape != .quarter else { return "bent " + bendSize.words }
        return (preBent ? "pre-bent " : "bent ") + bendSize.words + (releases ? " and released" : "")
    }

    // MARK: - Sliding off (ADR 0420 D4)

    /// Whether a finger is on the string to slide off it: not on an open one.
    var canSlideOff: Bool { fret > 0 }

    // MARK: - All of them

    /// Whether anything is drawn on the note itself: a bend, vibrato or a slide off.
    var hasMarks: Bool { bendShape != nil || vibrato || slideOff != nil }

    /// The marks in words, in the order they're heard: *bent a whole step*, *with vibrato*, *slid off down the
    /// neck*. Empty for a plain note.
    var marksWords: [String] {
        let off = slideOff.map { $0 == .downward ? "slid off down the neck" : "slid off up the neck" }
        return [bendWords, vibrato ? "with vibrato" : nil, off].compactMap { $0 }
    }
}

extension PieceLabel {
    /// Whether it ends by sliding off (ADR 0420 D4). Nothing is left at its fret then, so it can't be held on.
    var slidesOff: Bool { frettedNotes.contains { $0.slideOff != nil } }
}
