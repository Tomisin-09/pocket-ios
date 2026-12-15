import SwiftUI

/// The Transcribe card's path (ADR 0374 D1): **Count · Name · Tab**, each done (filled, ✓), next (ringed,
/// bold) or later (grey), joined by lines that take up the row. Read by VoiceOver as one line, *Count, done.
/// Name, next. Tab, later.* Where they don't fit on one line (a small phone, large text), they go one under
/// the other, without the lines. The states are `TranscribeCard.steps`'.
struct TranscribeStepsView: View {
    let steps: [TranscribeCard.Step]

    /// The badge grows with the text inside it.
    @ScaledMetric(relativeTo: .caption) private var badge: CGFloat = 22

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 6) {
                ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                    if index > 0 {
                        Capsule()
                            .fill(PocketColor.surfaceBorder)
                            .frame(minWidth: 10, maxWidth: .infinity, maxHeight: 1.5)
                    }
                    stepView(index, step)
                        .fixedSize()
                }
            }
            VStack(alignment: .leading, spacing: 6) {
                ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                    stepView(index, step)
                }
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(TranscribeCard.spoken(steps))
        .accessibilityIdentifier("transcribe.steps")
    }

    private func stepView(_ index: Int, _ step: TranscribeCard.Step) -> some View {
        HStack(spacing: 6) {
            ZStack {
                switch step.state {
                case .done:
                    // Filled the way the app fills a button (`practiceCTA` with `background` ink, ADR 0373).
                    Circle().fill(PocketColor.practiceCTA)
                    Image(systemName: "checkmark")
                        .font(.futura(.caption2, weight: .bold))
                        .foregroundStyle(PocketColor.background)
                case .next:
                    Circle().strokeBorder(PocketColor.practice, lineWidth: 2)
                    Text("\(index + 1)")
                        .font(.futura(.caption, weight: .bold))
                        .foregroundStyle(PocketColor.practice)
                case .later:
                    Circle().strokeBorder(PocketColor.surfaceBorder, lineWidth: 1.5)
                    Text("\(index + 1)")
                        .font(.futura(.caption))
                        .foregroundStyle(PocketColor.textSecondary)
                }
            }
            .frame(width: badge, height: badge)
            Text(step.title)
                .font(.futura(.subheadline, weight: step.state == .next ? .bold : nil))
                .foregroundStyle(step.state == .later ? PocketColor.textSecondary : PocketColor.textPrimary)
        }
    }
}

/// The tab a piece will become (ADR 0374 D2), blank: the tuner's strings, thinnest first, as tab names them
/// (`TabLine.stringNames`), with *Your tab appears here* over them. It shows what counting and naming make
/// before there's anything to draw.
struct BlankTabView: View {
    let strings: [String]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(strings.enumerated()), id: \.offset) { _, name in
                HStack(spacing: 6) {
                    Text(name)
                        .font(.pocketMono(.caption2))
                        .foregroundStyle(PocketColor.textSecondary)
                    Rectangle()
                        .fill(PocketColor.gridLine)
                        .frame(height: 1)
                }
                .frame(minHeight: 14)
            }
        }
        .overlay {
            Text("Your tab appears here")
                .font(.futura(.footnote))
                .foregroundStyle(PocketColor.textSecondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(Capsule().fill(PocketColor.surfaceStandard))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Your tab appears here")
    }
}
