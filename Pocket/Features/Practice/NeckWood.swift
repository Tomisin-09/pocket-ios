import SwiftUI

/// **The neck as a guitar's** (ADR 0336 D7): the board from the nut on, the fret wires, the inlays on the
/// wood and the strings, thicker towards the low one. Drawn under the editors' spots (`FretNeckBoard`'s
/// `.guitar` look), in the board's coordinates (`NeckGeometry`), so a spot sits between two wires as a
/// fretted note does, and the open column stays off the wood, left of the nut. Only drawn: the spots are
/// what take a tap, and it says nothing to VoiceOver.
///
/// Its colours are ink at an opacity, as the surface roles are, so the wood reads on the dark canvas and on
/// the cream one, and in every theme. The board is that ink over the canvas colour, drawn opaque, so a name
/// can sit on a patch of the same wood (`Patch`) that hides the string under its letters: a name with a
/// string through it reads as struck out. The strings start at the nut, so the open column, off the wood,
/// has nothing through its names either.
struct NeckWood: View {
    let stringCount: Int
    let maxFret: Int
    /// The space above the top string, as the board's.
    let headroom: CGFloat
    /// The spots a dot is drawn on: an inlay beside one is left out (`shownInlays`, ADR 0337 D7).
    var dots: Set<NeckSpot> = []

    var body: some View {
        Canvas { context, size in
            let top = headroom, bottom = size.height
            let ink = PocketColor.ink
            // The board, from the nut to past the last fret, its far end rounded.
            let board = CGRect(x: Self.nutX, y: top, width: max(size.width - Self.nutX, 0), height: bottom - top)
            let wood = UnevenRoundedRectangle(bottomTrailingRadius: 12, topTrailingRadius: 12).path(in: board)
            context.fill(wood, with: .color(PocketColor.background))
            context.fill(wood, with: .color(ink.opacity(Self.boardInk)))
            for fret in 2...max(maxFret, 2) where fret <= maxFret {
                let wire = CGRect(x: Self.wireX(before: fret) - 1, y: top, width: 2, height: bottom - top)
                context.fill(Path(wire), with: .color(PocketColor.line(0.24)))
            }
            for inlay in Self.shownInlays(stringCount: stringCount, maxFret: maxFret, headroom: headroom, dots: dots) {
                context.fill(Path(ellipseIn: CGRect(x: inlay.x - 4.5, y: inlay.y - 4.5, width: 9, height: 9)),
                             with: .color(PocketColor.line(0.1, increased: 0.35)))
            }
            let nut = CGRect(x: Self.nutX - 2, y: top - 2, width: 4, height: bottom - top + 4)
            context.fill(Path(roundedRect: nut, cornerRadius: 2), with: .color(PocketColor.line(0.82)))
            for string in 0..<stringCount {
                let width = Self.stringWidth(string, of: stringCount)
                let rowY = NeckGeometry.center(string: string, fret: 0, headroom: headroom).y
                context.fill(Path(CGRect(x: Self.nutX, y: rowY - width / 2, width: size.width - Self.nutX,
                                         height: width)),
                             with: .color(PocketColor.line(0.56, increased: 0.75)))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

extension NeckWood {
    /// How much ink colours the board, over the canvas.
    static let boardInk = 0.14

    /// A piece of the board's colour, for what sits on the wood and has to hide the string under it: an empty
    /// spot's name, and a dot whose fill is see-through (`NeckSpotDot`).
    struct Patch: View {
        var body: some View {
            ZStack {
                PocketColor.background
                PocketColor.ink.opacity(NeckWood.boardInk)
            }
        }
    }

    // The geometry below is `nonisolated`: CI's Swift 6.0 makes a View's statics main-actor, and
    // `NeckWoodTests` calls them from XCTest's nonisolated context (as #491's `nameSource`).

    /// The nut's middle: in the gap between the open column and fret 1's.
    nonisolated static var nutX: CGFloat { wireX(before: 1) }

    /// The middle of the gap before `fret`'s column, where its wire is: the fret a note is played behind.
    nonisolated static func wireX(before fret: Int) -> CGFloat {
        CGFloat(fret) * NeckGeometry.pitch - (NeckGeometry.pitch - NeckGeometry.cellSize) / 2
    }

    /// How thick a string is drawn, thinnest first as the rows are: a guitar's six from 1 to 2.5 points,
    /// and fewer strings take the thick end, since a bass's four are its low four.
    nonisolated static func stringWidth(_ string: Int, of count: Int) -> CGFloat {
        let widths: [CGFloat] = [1, 1, 1.5, 1.5, 2, 2.5]
        let index = widths.count - (count - string)
        return widths[min(max(index, 0), widths.count - 1)]
    }

    /// The inlays on the wood: one at 3, 5, 7, 9, 15, 17, 19 and 21, centred across the strings, and two at
    /// 12 and 24, a string's pitch either side of the centre. The frets `FretboardGrid` marks.
    nonisolated static func inlays(stringCount: Int, maxFret: Int, headroom: CGFloat) -> [CGPoint] {
        let middle = headroom + CGFloat(stringCount - 1) / 2 * NeckGeometry.pitch + NeckGeometry.cellSize / 2
        return (1...max(maxFret, 1)).flatMap { fret -> [CGPoint] in
            let spotX = NeckGeometry.center(string: 0, fret: fret, headroom: 0).x
            if FretboardGrid.doubleInlayFrets.contains(fret) {
                return [CGPoint(x: spotX, y: middle - NeckGeometry.pitch),
                        CGPoint(x: spotX, y: middle + NeckGeometry.pitch)]
            }
            return FretboardGrid.singleInlayFrets.contains(fret) ? [CGPoint(x: spotX, y: middle)] : []
        }
    }

    /// The inlays to draw: all of them, less any with a dot on a string either side of it at its fret (ADR 0337
    /// D7). An inlay is a 9-point circle half a pitch from the strings beside it, so it touched a dot there and
    /// read as a second, smaller note under it, the G string's at 5 and 7 most of all. A real one goes under the
    /// finger that frets the note; here it goes while the dot is there.
    nonisolated static func shownInlays(stringCount: Int, maxFret: Int, headroom: CGFloat,
                                        dots: Set<NeckSpot>) -> [CGPoint] {
        let all = inlays(stringCount: stringCount, maxFret: maxFret, headroom: headroom)
        guard !dots.isEmpty else { return all }
        return all.filter { inlay in
            let fret = Int(((inlay.x - NeckGeometry.cellSize / 2) / NeckGeometry.pitch).rounded())
            // Where it sits down the board, in strings: 2.5 between the G and the D, 2 on a string itself.
            let row = (inlay.y - headroom - NeckGeometry.cellSize / 2) / NeckGeometry.pitch
            let beside = [Int(row.rounded(.down)), Int(row.rounded(.up))]
            return !beside.contains { dots.contains(NeckSpot(string: $0, fret: fret)) }
        }
    }
}
