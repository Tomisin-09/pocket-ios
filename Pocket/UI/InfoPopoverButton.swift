import SwiftUI

/// The **ⓘ on its own**: a tappable info glyph that reveals an explanation in a compact popover.
/// The half of `FieldInfoLabel` that isn't the title — for rows whose title is already something
/// else (a toggle, a skill name), so there is still one ⓘ grammar in the app rather than two.
///
/// ⚠ **Put it beside a row's control, never inside it.** A `Button` nested in another `Button`'s
/// label fires both on one tap; a skill row that toggles on tap must lay the name and this glyph
/// out as two siblings (ADR 0216 D5).
struct InfoPopoverButton: View {
    /// What the explanation is about — read by VoiceOver as *"About \(subject)"*.
    let subject: String
    let info: String
    @State private var showingInfo = false

    var body: some View {
        Button {
            showingInfo = true
        } label: {
            Image(systemName: "info.circle")
                .font(.futura(.footnote))
                .foregroundStyle(PocketColor.textSecondary)
                // A glyph this small is a hard target in a list row; the frame is the target.
                .frame(width: 32, height: 32)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plainInSheet)
        .accessibilityLabel("About \(subject)")
        .popover(isPresented: $showingInfo) {
            InfoExplanation(title: subject, text: info)
        }
    }
}

/// What an ⓘ shows, for `InfoPopoverButton` and `FieldInfoLabel` alike: its explanation in a compact
/// popover beside the glyph, or, at the **accessibility text sizes**, in a sheet that scrolls, under the
/// name of what it explains. A popover 260 points wide can't hold a long explanation at those sizes:
/// Repeats' four lines ran off the top of the screen and were cut down the left (2026-12-14).
struct InfoExplanation: View {
    /// What it explains: the sheet's heading. The popover sits beside it, so it needs none.
    let title: String
    let text: String
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if typeSize.isAccessibilitySize {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(title)
                        .font(.futura(.headline))
                        .foregroundStyle(PocketColor.textPrimary)
                    explanation
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
            .presentationCompactAdaptation(.sheet)
        } else {
            explanation
                // Force the text to report its full height for the fixed width, so the popover
                // grows to fit instead of clipping to a compact two-line callout.
                .frame(width: 260, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
                .padding()
                .presentationCompactAdaptation(.popover)
        }
    }

    private var explanation: some View {
        Text(text)
            .font(.futura(.callout))
            .foregroundStyle(PocketColor.textPrimary)
            .multilineTextAlignment(.leading)
    }
}
