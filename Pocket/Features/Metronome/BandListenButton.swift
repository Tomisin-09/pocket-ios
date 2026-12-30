import SwiftUI

/// **Listen**, on the Groove and Chords pages (ADR 0430 D4), and *With Rock* beside it (ADR 0431 D6): it reads *Stop* while
/// what it plays is sounding, at the same width, so nothing beside it moves.
struct BandListenButton: View {
    /// What it plays, for VoiceOver: *Listen to Rock*.
    let what: String
    var words = "Listen"
    /// In the band's colour, or in its wash beside one that is.
    var isFirst = true
    /// The Chords page has three of these.
    var id = "bandListen"
    let isSounding: Bool
    let toggle: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Button {
            toggle()
            haptic(.light)
        } label: {
            HStack(spacing: 8) {
                Image(systemName: isSounding ? "stop.fill" : "play.fill")
                    .font(.footnote)
                Text(words)
                    .hidden()
                    .overlay(alignment: .leading) {
                        if isSounding { Text("Stop").fixedSize() } else { Text(words) }
                    }
                    // *With Sangotedo Rhythm* is wider than the card at the largest sizes.
                    .lineLimit(typeSize.isAccessibilitySize ? 2 : 1)
                    .multilineTextAlignment(.leading)
            }
            .bandPill(filled: isFirst)
        }
        .buttonStyle(.plainInSheet)
        .accessibilityLabel(isSounding ? "Stop" : "Listen to \(what)")
        .accessibilityIdentifier(id)
    }
}

extension View {
    /// A button's label as the band's cards draw it: a pill in the band's colour, or in its wash.
    func bandPill(filled: Bool) -> some View { modifier(BandPill(filled: filled)) }
}

private struct BandPill: ViewModifier {
    let filled: Bool
    @Environment(\.bandTint) private var tint
    @Environment(\.bandCardWash) private var wash

    func body(content: Content) -> some View {
        content
            .font(.futura(.callout))
            .lineLimit(1)
            .minimumScaleFactor(0.6)            // *Set to 100 BPM* at the largest text sizes
            .foregroundStyle(filled ? PocketColor.background : PocketColor.textPrimary)
            .padding(.horizontal, 16)
            .padding(.vertical, 6)
            .frame(minHeight: 44)
            // Round at the ends, and still inside its corners when the words take two lines.
            .background(RoundedRectangle(cornerRadius: 22).fill(filled ? tint : wash))
            .contentShape(RoundedRectangle(cornerRadius: 22))
    }
}
