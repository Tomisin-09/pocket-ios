import SwiftUI

/// The **opt-in tracing guide** for `FretboardDrillEditor` (ADR 0107, kept as it is by ADR 0336 D1): a scale's
/// or an arpeggio's notes marked across the whole shared neck (`NeckGuide`), roots ringed, so a player traces
/// and taps them: scales on the Scales canvas (incl. the symmetric ones the box generator can't produce), or
/// chord tones on the Arpeggios canvas, per the editor's `guideCatalog`. Purely a drawing aid: nothing snaps,
/// the player still places each note by hand.
///
/// Since ADR 0337 D2 it's one pill on the neck's top row, beside *Names*, saying what it marks (*Off*,
/// *A Minor Pentatonic*), and the key and the scale are picked together on its sheet (`NeckGuideSheet`). Two
/// menus side by side made the row wrap, and nineteen scales were past what a menu holds. The last one picked
/// is kept on the phone, so the next drawing opens on it (D6).
extension FretboardDrillEditor {
    /// The pill, where the editor offers a guide; nothing where it doesn't.
    @ViewBuilder var guideSlot: some View {
        if referenceEnabled { guideButton }
    }

    private var guideButton: some View {
        let title = Self.guideTitle(scale: referenceScale?.name, root: referenceRoot, spelling: guideSpelling)
        return Button {
            showingGuide = true
        } label: {
            HStack(spacing: 8) {
                // At its own width, so the pill has the rest. A caption free to wrap split the width with the
                // pill, and a short title like *Off*, the less flexible of the two, got a sliver: "…", or "O ff".
                Text("Guide")
                    .foregroundStyle(PocketColor.textSecondary)
                    .fixedSize()
                HStack(spacing: 4) {
                    // Scaled down only where even the rest isn't enough: the longest names on a narrow phone.
                    Text(title)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Image(systemName: "chevron.up.chevron.down").font(.system(size: 9))
                }
                .foregroundStyle(PocketColor.practice)
                .padding(.horizontal, 10)
                .frame(height: 32)
                .background(PocketColor.surfaceSubtle, in: Capsule())
            }
            .font(.futura(.caption, weight: .semibold))
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .layoutPriority(1)
        .accessibilityLabel("Guide")
        .accessibilityValue(title)
        .accessibilityInputLabels(["Guide", title])
        .accessibilityIdentifier("drill.guide")
    }

    /// What the pill says: *Off*, or the key and the scale, *A Minor Pentatonic*, spelled as the key menu
    /// spells its roots.
    nonisolated static func guideTitle(scale: String?, root: Int, spelling: NoteSpelling) -> String {
        guard let scale else { return "Off" }
        return "\(spelling.name(pitchClass: root)) \(scale)"
    }

    var guideSheet: some View {
        NeckGuideSheet(scale: Binding(get: { referenceScale }, set: { referenceScale = $0 }), root: $referenceRoot,
                       catalog: guideCatalog, spelling: guideSpelling)
    }
}
