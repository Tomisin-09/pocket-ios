import CoreGraphics

/// The part of a puzzle's neck that's lit (ADR 0404 D2): where the answer can be, these strings along these
/// frets.
struct QuizNeckLight: Equatable, Sendable {
    let strings: Set<Int>
    let frets: Set<Int>

    func contains(_ spot: NeckSpot) -> Bool { strings.contains(spot.string) && frets.contains(spot.fret) }

    /// A lit rectangle: neighbouring strings along neighbouring frets.
    struct Block: Hashable, Sendable {
        let strings: ClosedRange<Int>
        let frets: ClosedRange<Int>
    }

    /// The lit part as the rectangles it's drawn in, so an outline goes round each and never between two cells
    /// of one. The dots' frets apart from one another are one rectangle each.
    var blocks: [Block] {
        Self.runs(strings).flatMap { strings in Self.runs(frets).map { Block(strings: strings, frets: $0) } }
    }

    /// Numbers next to one another, together.
    private static func runs(_ numbers: Set<Int>) -> [ClosedRange<Int>] {
        numbers.sorted().reduce(into: []) { runs, number in
            if let last = runs.last, last.upperBound == number - 1 {
                runs[runs.count - 1] = last.lowerBound...number
            } else {
                runs.append(number...number)
            }
        }
    }
}

/// A puzzle's neck as a grid (ADR 0404 D2): the strings' names, a narrower column for the open strings where the
/// nut shows, and the frets sharing the rest evenly. It says which fret a finger is on, and where a fret is.
struct QuizNeckGrid: Equatable, Sendable {
    let strings: Int
    let frets: ClosedRange<Int>
    let labelWidth: CGFloat
    let openWidth: CGFloat
    /// The strings and frets, the names beside them included.
    let size: CGSize

    /// How far off the neck a finger still counts, so an outside string or fret isn't lost to a tap just past
    /// it. Farther off, the tap is let go.
    static let slack: CGFloat = 16

    private var hasOpenColumn: Bool { frets.lowerBound == 0 }
    private var rowHeight: CGFloat { size.height / CGFloat(max(1, strings)) }
    private var firstFretEdge: CGFloat { labelWidth + (hasOpenColumn ? openWidth : 0) }
    private var fretWidth: CGFloat {
        max(0, size.width - firstFretEdge) / CGFloat(max(1, frets.count - (hasOpenColumn ? 1 : 0)))
    }

    /// Where a fret's cell is on its string.
    func frame(of spot: NeckSpot) -> CGRect {
        let top = CGFloat(spot.string) * rowHeight
        if spot.fret == 0, hasOpenColumn {
            return CGRect(x: labelWidth, y: top, width: openWidth, height: rowHeight)
        }
        let place = spot.fret - (hasOpenColumn ? 1 : frets.lowerBound)
        return CGRect(x: firstFretEdge + CGFloat(place) * fretWidth, y: top, width: fretWidth, height: rowHeight)
    }

    /// The rectangle a lit block covers.
    func frame(of block: QuizNeckLight.Block) -> CGRect {
        frame(of: NeckSpot(string: block.strings.lowerBound, fret: block.frets.lowerBound))
            .union(frame(of: NeckSpot(string: block.strings.upperBound, fret: block.frets.upperBound)))
    }

    /// The fret under a finger; `nil` off the neck. The strings' names are the lowest fret's.
    func spot(at point: CGPoint) -> NeckSpot? {
        let whole = CGRect(origin: .zero, size: size).insetBy(dx: -Self.slack, dy: -Self.slack)
        guard whole.contains(point), rowHeight > 0, fretWidth > 0 else { return nil }
        let string = min(max(Int((point.y / rowHeight).rounded(.down)), 0), strings - 1)
        guard point.x >= firstFretEdge else { return NeckSpot(string: string, fret: frets.lowerBound) }
        let place = Int(((point.x - firstFretEdge) / fretWidth).rounded(.down))
        return NeckSpot(string: string, fret: min(place + (hasOpenColumn ? 1 : frets.lowerBound), frets.upperBound))
    }

    /// What a finger does as it lifts: answers, plays a fret that can't be the answer, or neither.
    enum Lift: Equatable, Sendable {
        case answers(NeckSpot), plays(NeckSpot), nothing
    }

    /// A finger that pressed at `start` and lifts at `end`. It answers with the place it means there, which `aim`
    /// gives. Where that's nothing, a tap plays the fret it's on (ADR 0404 D1), and a slide that ends there has let
    /// go of its answer, as one that ends off the neck has.
    func lift(from start: CGPoint, at end: CGPoint, aim: (NeckSpot) -> NeckSpot?) -> Lift {
        guard let spot = spot(at: end) else { return .nothing }
        if let meant = aim(spot) { return .answers(meant) }
        return self.spot(at: start) == spot ? .plays(spot) : .nothing
    }
}
