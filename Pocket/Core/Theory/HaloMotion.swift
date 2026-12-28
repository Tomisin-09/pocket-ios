import Foundation

/// How the glow moves on the neck when a note sounds (ADR 0234 D5), shaped by **how it was played**, so the
/// lick is seen the way it's played and not only where. It replaces 0227 D2's one pop for every note.
///
/// How a note was reached comes first, since that's what's heard first: a hammer-on, pull-off or slide from
/// the tap before, or a lead-in inside the note (ADR 0230). A bend held on the tap before and let down on
/// this one glides down from the bent pitch, at this tap's own time (ADR 0296 D7). A note reached plainly then
/// shows what's done to it: a bend glides to where it lands, a released one glides there and back, a pre-bend
/// lights at the pitch it was bent to and, let down, glides down from it (ADR 0288), a quarter step curls
/// halfway to the next fret, a slide off runs along the string and out (ADR 0420), vibrato shakes. Anything
/// else pops. With Reduce Motion every one of them only fades, where the note is placed (the view decides
/// that, not this).
///
/// Pure and SwiftUI-free (AGENTS.md), so which glow a note gets is unit-tested.
enum HaloMotion: Equatable, Sendable {
    /// Picked: it pops in where it was played.
    case pop(NeckSpot)
    /// Bent: it lights where the bend starts, then glides to where it lands. Up from the fret for a bend;
    /// down to the fret for a pre-bend let down (ADR 0288).
    case bend(from: NeckSpot, to: NeckSpot)
    /// Bent and released (ADR 0288): it lights on the fret, glides up to `peak`, and comes back.
    case bendAndRelease(from: NeckSpot, peak: NeckSpot)
    /// Curled up a quarter step (ADR 0420 D3): it lights on the fret and leans halfway to the next.
    case curl(NeckSpot)
    /// Slid off to no fret (ADR 0420 D4): it lights on the note, then runs along the string and goes out.
    case slideOff(NeckSpot, down: Bool)
    /// Vibrato: it shakes on the note.
    case vibrato(NeckSpot)
    /// Hammered on or pulled off: the fret it came from flashes, then the glow snaps to the note.
    case legato(from: NeckSpot, to: NeckSpot)
    /// Slid: it travels along the string from the fret it came from.
    case slide(from: NeckSpot, to: NeckSpot)
    /// Slid in from nowhere: it comes in along the string from below or above, as the lead-in's arrow is
    /// drawn.
    case slideIn(to: NeckSpot, fromBelow: Bool)

    /// Where the glow ends up.
    var end: NeckSpot {
        switch self {
        case .pop(let spot), .vibrato(let spot), .bendAndRelease(let spot, _), .curl(let spot),
             .slideOff(let spot, _): return spot
        case .bend(_, let to), .legato(_, let to), .slide(_, let to), .slideIn(let to, _): return to
        }
    }

    /// The glow for each note of tap `index`, one per note: a note with a lead-in moves from where it
    /// started, and a note held in a chord (ADR 0252 D1) glows as its own marks say.
    static func motions(into index: Int, of labels: [PieceLabel?], maxFret: Int = PieceLabel.maxFret) -> [HaloMotion] {
        guard labels.indices.contains(index), case .fretted(let notes, _, let into)? = labels[index] else { return [] }
        let before = index > 0 ? labels[index - 1]?.frettedNotes ?? [] : []
        // A join from the tap before counts only when it still fits, as the tab and the strip read it.
        let join = into.flatMap { NeckJoin.fits($0, into: index, of: labels) ? $0 : nil }
        return notes.map { note in
            let spot = NeckSpot(string: note.string, fret: note.fret)
            if let leadIn = note.leadIn, leadIn.direction(into: note.fret) != nil {
                switch leadIn.from {
                case .fret(let start):
                    return reached(spot, from: NeckSpot(string: note.string, fret: start), by: leadIn.join)
                case .below: return .slideIn(to: spot, fromBelow: true)
                case .above: return .slideIn(to: spot, fromBelow: false)
                }
            }
            if join == .release {
                // The bent note comes down from where it was bent; one held beside it in a shape glows as
                // its own marks say.
                if let previous = before.first(where: { $0.string == note.string }), previous.bend > 0 {
                    return .bend(from: NeckSpot(string: note.string, fret: min(previous.bentFret, maxFret)), to: spot)
                }
                return note.vibrato ? .vibrato(spot) : .pop(spot)
            }
            if let join, let previous = before.first(where: { $0.string == note.string }) {
                return reached(spot, from: NeckSpot(string: note.string, fret: previous.fret), by: join)
            }
            if let shape = note.bendShape {
                return bent(spot, shape, to: NeckSpot(string: note.string, fret: min(note.bentFret, maxFret)),
                            vibrato: note.vibrato)
            }
            if let slideOff = note.slideOff { return .slideOff(spot, down: slideOff == .downward) }
            return note.vibrato ? .vibrato(spot) : .pop(spot)
        }
    }

    /// A bent note's glow, from the fret `spot` and the bent pitch `peak`. A pre-bend is heard only at the
    /// bent pitch, so that's where it lights, and where it shakes when it has vibrato.
    private static func bent(_ spot: NeckSpot, _ shape: FrettedNote.BendShape, to peak: NeckSpot,
                             vibrato: Bool) -> HaloMotion {
        switch shape {
        case .bend: return .bend(from: spot, to: peak)
        case .bendAndRelease: return .bendAndRelease(from: spot, peak: peak)
        case .preBend: return vibrato ? .vibrato(peak) : .pop(peak)
        case .preBendAndRelease: return .bend(from: peak, to: spot)
        case .quarter: return .curl(spot)
        }
    }

    private static func reached(_ spot: NeckSpot, from start: NeckSpot, by join: Join) -> HaloMotion {
        join == .slide ? .slide(from: start, to: spot) : .legato(from: start, to: spot)
    }
}
