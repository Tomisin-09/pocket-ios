import SwiftUI

/// **Link | File**, at the top of a send screen (ADR 0392), under the name of what's being sent and over a line saying
/// what the chosen one is.
///
/// Drawn here rather than with `Picker(.segmented)`: a system segment holds a picture or a word, not both, and one
/// segment can't be turned off, which is what Link needs when a routine is too long for one. `QuizSegments` and
/// `MarkSegments` draw their own for the same reasons.
struct SendWaySection: View {
    let title: String
    /// The one lit: `file` when it's too long for a link, whatever was chosen.
    let way: SendWay
    let fitsInALink: Bool
    let note: String
    let choose: (SendWay) -> Void

    var body: some View {
        Section {
            // Side by side where both words fit, else one over the other: the largest text on a small phone.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 0) { segments }
                VStack(spacing: 0) { segments }
            }
            .padding(3)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(PocketColor.surfaceStandard))
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Send as")
            .listRowInsets(EdgeInsets())
            .listRowBackground(PocketColor.background)
            .listRowSeparator(.hidden)
        } header: {
            // As it's written: iOS 18 puts a header in capitals, and Am7 in capitals is another chord.
            Text(title).textCase(nil)
        } footer: {
            Text(note).font(.futura(.footnote)).foregroundStyle(PocketColor.textSecondary)
        }
    }

    private var segments: some View {
        ForEach(SendWay.allCases, id: \.self) { option in
            segment(option, isOn: option == way, isOff: option == .link && !fitsInALink)
        }
    }

    private func segment(_ option: SendWay, isOn: Bool, isOff: Bool) -> some View {
        Button {
            haptic(.light)
            choose(option)
        } label: {
            HStack(spacing: 7) {
                Image(systemName: option.symbol)
                Text(option.title).lineLimit(1)
            }
            // The wider word takes the room it needs, rather than half and an ellipsis.
            .fixedSize()
            .font(.futura(.subheadline, weight: isOn ? .bold : nil))
            .foregroundStyle(PocketColor.textPrimary)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 38)
            .background(RoundedRectangle(cornerRadius: 19, style: .continuous)
                .fill(isOn ? PocketColor.surfaceEmphasis : .clear))
            .contentShape(Rectangle())
        }
        // Never the default style: two default buttons in one Form row both fire.
        .buttonStyle(.plain)
        .disabled(isOff)
        .opacity(isOff ? 0.35 : 1)
        .accessibilityLabel(option.title)
        .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
    }
}
