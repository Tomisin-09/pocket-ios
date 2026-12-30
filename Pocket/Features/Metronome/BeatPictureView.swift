import SwiftUI

/// Two bars drawn (`BeatPicture`), on the Groove page's card and the Chords page's: a lane for the cymbals, the snare and the
/// kick, or for the chord, its bass or a string, with a line where each beat falls and a dot for each hit.
struct BeatPictureView: View {
    let picture: BeatPicture
    @Environment(\.bandTint) private var tint
    /// The names' column at its narrowest, so the beats stay where they are from one picture to the next.
    @ScaledMetric(relativeTo: .footnote) private var nameWidth: CGFloat = 52
    @ScaledMetric(relativeTo: .footnote) private var laneHeight: CGFloat = 18
    private let gap: CGFloat = 3

    var body: some View {
        let lanes = picture.lanes
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: gap) {
                ForEach(lanes) { lane in
                    Text(lane.name)
                        .font(.futura(.footnote))
                        .foregroundStyle(PocketColor.textSecondary)
                        .frame(height: laneHeight)
                }
            }
            .padding(.trailing, 6)
            .frame(minWidth: nameWidth, alignment: .leading)
            .fixedSize()                // Outside the frame, or it stops at half the card.
            Canvas { context, size in
                for (row, lane) in lanes.enumerated() {
                    let top = CGFloat(row) * (laneHeight + gap)
                    draw(lane, in: context, CGRect(x: 0, y: top, width: size.width, height: laneHeight))
                }
            }
            .frame(height: CGFloat(lanes.count) * (laneHeight + gap) - gap)
        }
    }

    private func draw(_ lane: BeatPicture.Lane, in context: GraphicsContext, _ row: CGRect) {
        // Half the widest dot at each end, so one on the first beat is drawn whole.
        let edge = Self.width(.hard) / 2
        let room = row.width - 2 * edge
        let beats = BeatPicture.bars * picture.beatsPerBar
        for beat in 0..<beats {
            let across = edge + room * CGFloat(beat) / CGFloat(beats)
            let line = CGRect(x: across - 0.5, y: row.minY, width: 1, height: row.height)
            context.fill(Path(line), with: .color(PocketColor.surfaceBorder))
        }
        for dot in lane.dots {
            let width = Self.width(dot.strength)
            let circle = CGRect(x: edge + room * dot.place - width / 2, y: row.midY - width / 2,
                                width: width, height: width)
            context.fill(Path(ellipseIn: circle), with: .color(tint))
        }
    }

    private static func width(_ strength: DrumSound.Strength) -> CGFloat {
        switch strength {
        case .soft: 4
        case .medium: 7
        case .hard: 10
        }
    }
}
