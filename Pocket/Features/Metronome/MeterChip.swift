import SwiftUI

/// **The time signature and the feel**, in one pill under the beats, which opens the sheet they're set in: *4/4*, or *7/8 · 2+2+3 ·
/// Custom · ♪ · Swing light*. On one line. In large text it's a card with as many as it takes, where the longest was cut (ADR 0440 D7).
struct MeterChip: View {
    let feel: ClickFeel
    let open: () -> Void
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        Button(action: open) {
            Group {
                if textSize.isAccessibilitySize {
                    Text("\(meter)\(rest)\u{A0}\(arrow)")
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.vertical, 6)
                } else {
                    HStack(spacing: 6) {
                        meter
                        if !feel.summaryParts.isEmpty { rest }
                        arrow
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                }
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 44)
            .background(RoundedRectangle(cornerRadius: textSize.isAccessibilitySize ? 24 : 999)
                .fill(PocketColor.metronomeCardWash))
        }
        .buttonStyle(.plainInSheet)
        .accessibilityLabel("Time and feel. \(feel.spokenSummary)")
    }

    private var meter: Text {
        Text(feel.signature.name).font(.pocketMono(.body)).foregroundStyle(PocketColor.textPrimary)
    }

    private var rest: Text {
        let isLarge = textSize.isAccessibilitySize, parts = feel.summaryParts
        let words = parts.isEmpty ? "" : (isLarge ? " " : "") + "· " + parts.joined(separator: " · ")
        return Text(words).font(.futura(.body)).foregroundStyle(PocketColor.textPrimary)
    }

    private var arrow: Text {
        Text(Image(systemName: "chevron.down")).font(.futura(.caption2)).foregroundStyle(PocketColor.textSecondary)
    }
}
