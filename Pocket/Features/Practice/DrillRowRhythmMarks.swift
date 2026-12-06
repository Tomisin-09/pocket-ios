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
struct DrillRowRhythmMarks: View {
    let rhythm: DrillRowRhythm
    let ties: [Bool]
    let chips: [Int: Anchor<CGRect>]
    var tint: Color = PocketColor.practice

    /// From the foot of a chip to the end of its stem, where the beam sits.
    static let stem: CGFloat = 12
    private static let beam: CGFloat = 3
    private static let beamGap: CGFloat = 2
    private static let flag: CGFloat = 8

    var body: some View {
        GeometryReader { proxy in
            let rects = chips.mapValues { proxy[$0] }
            ZStack(alignment: .topLeading) {
                stems(rects).stroke(PocketColor.textSecondary, lineWidth: 1.5)
                beams(rects).fill(PocketColor.textSecondary)
                tieArcs(rects).stroke(tint, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                ForEach(captions(rects), id: \.slot) { caption in
                    Text(caption.text)
                        .font(.futura(.caption2, weight: caption.isTriplet ? .semibold : .regular))
                        .italic(caption.isTriplet)
                        .foregroundStyle(PocketColor.textSecondary)
                        .fixedSize()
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

    /// The first beam at the stem's end, a sixteenth's second just above it. A note beamed to neither side
    /// gets a short flag; a sixteenth beamed only by the first beam gets a short second one, towards the note
    /// it's beamed to.
    private func beams(_ rects: [Int: CGRect]) -> Path {
        Path { path in
            for (slot, rect) in rects where rhythm.stemmed(slot) {
                let end = rect.maxY + Self.stem
                let second = end - Self.beam - Self.beamGap
                let sixteenth = rhythm.lengths[slot] == NoteLength.sixteenth.twelfths
                if rhythm.beamed(slot), let next = rects[slot + 1] {
                    let span = next.midX - rect.midX
                    path.addRect(CGRect(x: rect.midX, y: end - Self.beam, width: span, height: Self.beam))
                    if rhythm.doubleBeamed(slot) {
                        path.addRect(CGRect(x: rect.midX, y: second - Self.beam, width: span, height: Self.beam))
                    }
                }
                if rhythm.flagged(slot) {
                    path.addRect(CGRect(x: rect.midX, y: end - Self.beam, width: Self.flag, height: Self.beam))
                    if sixteenth {
                        path.addRect(CGRect(x: rect.midX, y: second - Self.beam, width: Self.flag, height: Self.beam))
                    }
                } else if sixteenth, !rhythm.doubleBeamed(slot), !rhythm.doubleBeamed(slot - 1) {
                    let towards: CGFloat = rhythm.beamed(slot) ? 1 : -1
                    let left = towards > 0 ? rect.midX : rect.midX - Self.flag
                    path.addRect(CGRect(x: left, y: second - Self.beam, width: Self.flag, height: Self.beam))
                }
            }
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
