import SwiftUI

/// The rows of dots in the count sheet (ADR 0225, 0374): the pass playing **now** on top, then the last few
/// finished passes, newest first. Each dot is a tap, placed where it fell across the region. Tap a
/// finished row to pick it for saving.
///
/// When passes agree, you have the count. Nothing here compares them for you.
///
/// Counting a new part (ADR 0376 D3), each row shades the lead-in, where a tap isn't counted.
struct PassRowsView: View {
    let model: CountTheNotesModel
    let player: ContinuousLoopPlayer
    let showsBeats: Bool

    var body: some View {
        VStack(spacing: 6) {
            if player.isPlaying {
                LivePassRow(model: model, player: player, marks: marks)
            }
            ForEach(model.finishedRows) { pass in
                Button {
                    model.selectedPassID = pass.id
                } label: {
                    PassRow(title: "Pass \(pass.id)", fractions: pass.taps.map { model.fraction(of: $0.seconds) },
                            count: pass.count, marks: marks, isSelected: pass.id == model.targetPass?.id,
                            lead: model.part?.lead)
                }
                .buttonStyle(.plainInSheet)
                .accessibilityLabel("Pass \(pass.id), \(pass.count) \(pass.count == 1 ? "note" : "notes")")
                .accessibilityAddTraits(pass.id == model.targetPass?.id ? .isSelected : [])
            }
            if !player.isPlaying && model.finishedRows.isEmpty {
                // Before the first pass, what the rows are for (ADR 0374 D4). Nothing compares them for you.
                Text("Your passes appear here, one row each. When two agree, you have the count.")
                    .font(.futura(.footnote))
                    .foregroundStyle(PocketColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private var marks: [CountGrid.Mark] { showsBeats ? model.grid?.marks ?? [] : [] }
}

/// The pass playing now, with a moving playhead. **The one view in Count the notes that reads the clock
/// every frame** (ADR 0153): it redraws on its own and tells the model only when the pass changes.
private struct LivePassRow: View {
    let model: CountTheNotesModel
    let player: ContinuousLoopPlayer
    let marks: [CountGrid.Mark]

    var body: some View {
        TimelineView(.animation) { _ in
            let position = player.loopClock().flatMap(TapTally.heardPosition)
            let passID = position.map { model.passes.id(forRunPass: $0.pass) }
            let taps = passID.flatMap { model.passes.pass(id: $0)?.taps } ?? []
            PassRow(title: "Now", fractions: taps.map { model.fraction(of: $0.seconds) },
                    count: taps.count, marks: marks, isSelected: false, isLive: true,
                    playhead: position.map { playheadFraction(within: $0.within) }, lead: model.part?.lead)
                .onChange(of: position?.pass) { _, pass in model.noteLive(runPass: pass) }
                .onAppear { model.noteLive(runPass: position?.pass) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("This pass, \(model.liveCount) \(model.liveCount == 1 ? "note" : "notes")")
    }

    private func playheadFraction(within: TimeInterval) -> Double {
        guard model.regionLength > 0 else { return 0 }
        return (within / model.regionLength).clamped(to: 0...1)
    }
}

/// One pass: its label, a track with a dot per tap, and the count.
private struct PassRow: View {
    let title: String
    let fractions: [Double]
    let count: Int
    let marks: [CountGrid.Mark]
    let isSelected: Bool
    var isLive = false
    var playhead: Double?
    /// The lead-in counting a new part (ADR 0376 D3), across the row, 0…1: shaded, with a line where the new
    /// part starts or ends.
    var lead: ClosedRange<Double>?
    @ScaledMetric(relativeTo: .caption) private var nameWidth: CGFloat = 52
    @ScaledMetric(relativeTo: .subheadline) private var countWidth: CGFloat = 28
    @Environment(\.dynamicTypeSize) private var textSize

    /// A name, the dots and the count on a line. At the accessibility text sizes the dots have the next line to themselves: between
    /// the two they had a third of a small iPhone, and *Pass 12* was broken in two (ADR 0440 D7).
    var body: some View {
        Group {
            if textSize.isAccessibilitySize {
                VStack(spacing: 4) {
                    HStack { name; Spacer(minLength: 8); notes }
                    track
                }
            } else {
                HStack(spacing: 8) {
                    name.frame(width: nameWidth, alignment: .leading)
                    track
                    notes.frame(width: countWidth, alignment: .trailing)
                }
            }
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 6)
        .background {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(isSelected ? PocketColor.surfaceSubtle : .clear)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(isSelected ? PocketColor.surfaceBorder : .clear)
        }
        .contentShape(Rectangle())
    }

    private var name: some View {
        Text(title)
            .font(.futura(.caption, weight: isLive ? .bold : nil))
            .foregroundStyle(isLive ? PocketColor.practice : PocketColor.textSecondary)
    }

    private var notes: some View {
        Text("\(count)")
            .font(.futura(.subheadline, weight: .bold))
            .monospacedDigit()
            .foregroundStyle(PocketColor.textPrimary)
    }

    private var track: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            ZStack(alignment: .leading) {
                if let lead, lead.upperBound > lead.lowerBound {
                    Rectangle()
                        .fill(PocketColor.surfaceEmphasis)
                        .frame(width: (lead.upperBound - lead.lowerBound) * width, height: 22)
                        .offset(x: lead.lowerBound * width)
                    // The edge of the new part: the lead's inner end.
                    Rectangle()
                        .fill(PocketColor.practice.opacity(0.6))
                        .frame(width: 1.5, height: 22)
                        .offset(x: (lead.lowerBound > 0 ? lead.lowerBound : lead.upperBound) * width - 0.75)
                }
                Rectangle()
                    .fill(PocketColor.gridLine)
                    .frame(height: 1)
                ForEach(Array(marks.enumerated()), id: \.offset) { _, mark in
                    Rectangle()
                        .fill(PocketColor.gridLine)
                        .frame(width: mark.isDownbeat ? 1.5 : 1, height: mark.isDownbeat ? 18 : 12)
                        .offset(x: mark.fraction * width)
                }
                ForEach(Array(fractions.enumerated()), id: \.offset) { _, fraction in
                    Circle()
                        .fill(PocketColor.practice)
                        .frame(width: 10, height: 10)
                        .offset(x: fraction * width - 5)
                }
                if let playhead {
                    Capsule()
                        .fill(PocketColor.textPrimary)
                        .frame(width: 2, height: 22)
                        .offset(x: playhead * width - 1)
                }
            }
            .frame(width: width, height: proxy.size.height)
        }
        .frame(height: 22)
    }
}
