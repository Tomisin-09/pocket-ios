import SwiftUI

/// Where each of the row's chips is, by slot: what the rhythm marks are drawn against.
struct DrillChipBoundsKey: PreferenceKey {
    static let defaultValue: [Int: Anchor<CGRect>] = [:]

    static func reduce(value: inout [Int: Anchor<CGRect>], nextValue: () -> [Int: Anchor<CGRect>]) {
        value.merge(nextValue()) { _, new in new }
    }
}

/// Draw your own's rhythm under and over the chips (ADR 0341 D3, D4): a stem under each note, beams joining
/// the notes shorter than a beat in one beat (two for sixteenths), a flag on one that stands alone, a 3 under
/// the middle of a triplet, a rest's length in beats under the rest, and an arc over a tied note from the
/// note it's held from. Drawn in one layer over the strip from the chips' bounds (`DrillChipBoundsKey`), so
/// chips of any width, the joins and the bar lines between them all line up. What to draw is
/// `DrillRowRhythm`'s; this only places it. Hidden from VoiceOver: each chip says its length and its tie.
///
/// The tab writer's strip draws it too (D9): all of it with a time signature, and only the ties on *None*,
/// where a tie still means "don't pick it again".
struct DrillRowRhythmMarks: View {
    let rhythm: DrillRowRhythm
    let ties: [Bool]
    let chips: [Int: Anchor<CGRect>]
    var tint: Color = PocketColor.practice
    /// Stems, beams and captions as well as the ties: off for a tab on *None*.
    var showsRhythm = true

    /// From the foot of a chip to the end of its stem, where the beam sits.
    static let stem: CGFloat = 12
    private static let beam: CGFloat = 3
    private static let beamGap: CGFloat = 2
    private static let flag: CGFloat = 8

    var body: some View {
        GeometryReader { proxy in
            let rects = chips.mapValues { proxy[$0] }
            ZStack(alignment: .topLeading) {
                if showsRhythm {
                    stems(rects).stroke(PocketColor.textSecondary, lineWidth: 1.5)
                    beams(rects).fill(PocketColor.textSecondary)
                }
                tieArcs(rects).stroke(tint, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                ForEach(showsRhythm ? captions(rects) : [], id: \.slot) { caption in
                    Text(caption.text)
                        .font(.futura(.caption2, weight: caption.isTriplet ? .semibold : .regular))
                        .italic(caption.isTriplet)
                        .foregroundStyle(PocketColor.textSecondary)
                        .fixedSize()
                        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)      // what the room under a stem holds
                        .position(caption.point)
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func stems(_ rects: [Int: CGRect]) -> Path {
        Path { path in
            for (slot, rect) in rects where rhythm.stemmed(slot) {
                path.move(to: CGPoint(x: rect.midX, y: rect.maxY + 2))
                path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY + Self.stem))
            }
        }
    }

    /// The beams and flags, as `DrillRowRhythm.beamRects` lays them out under the stems' ends.
    private func beams(_ rects: [Int: CGRect]) -> Path {
        let ends = rects.mapValues { CGPoint(x: $0.midX, y: $0.maxY + Self.stem) }
        return Path { path in
            path.addRects(rhythm.beamRects(ends: ends, beam: Self.beam, gap: Self.beamGap, flag: Self.flag))
        }
    }

    /// An arc over each tied chip, from the chip it's held from.
    private func tieArcs(_ rects: [Int: CGRect]) -> Path {
        Path { path in
            for (slot, rect) in rects where ties.indices.contains(slot) && ties[slot] {
                guard let held = rects[slot - 1] else { continue }
                let from = CGPoint(x: held.midX + 4, y: held.minY - 2)
                let to = CGPoint(x: rect.midX - 4, y: rect.minY - 2)
                path.move(to: from)
                path.addQuadCurve(to: to, control: CGPoint(x: (from.x + to.x) / 2, y: rect.minY - 12))
            }
        }
    }

    private struct Caption {
        let slot: Int
        let text: String
        let point: CGPoint
        let isTriplet: Bool
    }

    /// A triplet's 3 under its beam, and a rest's length in beats under the rest.
    private func captions(_ rects: [Int: CGRect]) -> [Caption] {
        rects.keys.sorted().compactMap { slot in
            guard let rect = rects[slot], rhythm.lengths.indices.contains(slot) else { return nil }
            if rhythm.tripletMark(slot) {
                return Caption(slot: slot, text: "3", point: CGPoint(x: rect.midX, y: rect.maxY + Self.stem + 8),
                               isTriplet: true)
            }
            guard !rhythm.stemmed(slot) else { return nil }
            return Caption(slot: slot, text: DrillRowRhythm.number(rhythm.lengths[slot]),
                           point: CGPoint(x: rect.midX, y: rect.maxY + 8), isTriplet: false)
        }
    }
}
