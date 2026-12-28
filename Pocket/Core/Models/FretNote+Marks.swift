import Foundation

/// A drill note's **marks**, its bend and vibrato (ADR 0336 D6) and a slide off its end (ADR 0420 D4), read and
/// written as the shared neck holds them, on a `FrettedNote`. The keys and their rules are `FrettedNote`'s (ADR
/// 0288 D3): a held bend under `bend`, a released one under `release`, `preBend` only on a bent note, and
/// `quarterBend` only on one that isn't. Pure and SwiftUI-free, so it's unit-tested.
extension FretNote {
    /// Where the note sits, without how it's played: its string and fret. What the board plots a dot for
    /// (`FretboardDrill.plottedPositions`), so a fret hammered once and picked once is one dot.
    var position: FretNote { FretNote(string: string, fret: fret) }

    /// The note with its marks, as the neck draws and edits it. `bend` is read first, as
    /// `FrettedNote`'s decoder reads it, so this build and an older one agree on a note that has both; a size
    /// outside ½ to 1½ steps reads as no bend, a pre-bend without a bend as none, and a slide off an open
    /// string, or a way off this build doesn't know, as none.
    var fretted: FrettedNote {
        var note = FrettedNote(string: string, fret: fret)
        if let bend, Self.bendSizes.contains(bend) {
            note.bend = bend
        } else if let release, Self.bendSizes.contains(release) {
            note.bend = release
            note.releases = true
        }
        note.preBent = preBend == true && note.bend > 0
        note.quarterBend = quarterBend == true && note.bend == 0
        note.vibrato = vibrato == true
        note.slideOff = note.canSlideOff ? slideOff.flatMap(SlideOff.init(rawValue:)) : nil
        return note
    }

    /// The fret a bend reaches, the bent pitch as a fret on the same string, or `nil` for a note that isn't
    /// bent, or only a quarter step. Read as `fretted` reads the bend, so the two never disagree.
    var bentFret: Int? {
        guard bend != nil || release != nil else { return nil }
        let note = fretted
        return note.bend > 0 ? note.bentFret : nil
    }

    /// This note with `marks`' bend, vibrato and slide off, and its own string, fret and technique. A mark that
    /// isn't there is written as no key at all, so an unmarked note stays byte-for-byte what it was.
    func marked(like marks: FrettedNote) -> FretNote {
        var note = self
        let bent = marks.bend > 0 && Self.bendSizes.contains(marks.bend)
        note.bend = bent && !marks.releases ? marks.bend : nil
        note.release = bent && marks.releases ? marks.bend : nil
        note.preBend = bent && marks.preBent ? true : nil
        note.quarterBend = marks.bendSize == .quarter ? true : nil
        note.vibrato = marks.vibrato ? true : nil
        note.slideOff = note.fret > 0 ? marks.slideOff?.rawValue : nil
        return note
    }

    /// A bend's sizes in semitones: ½, whole and 1½ steps (`FrettedNote.bends` without *None*).
    private static let bendSizes = 1...3
}
