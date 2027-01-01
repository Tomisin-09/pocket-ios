import SwiftUI

// Loop creation control strips (design brief §4.1 #9): the A/B span strip (ADR 0041)
// and the downbeat-placement strip (ADR 0024), each shown in place of the
// mode-instructions line for their respective flow.

/// The **A/B span** strip (ADR 0041), shown in place of the mode-instructions line
/// while a span is in play. Unlike `EditToolbar` there's no ✗/✓ gate and the
/// transport stays live: while forming it just prompts for B; once A↔B is set it
/// carries ▶ audition · the span times · **Save as loop** · **✕** clear. Saving
/// promotes the ephemeral span to a real loop; ✕ drops it and plays on through.
struct ABSpanBar: View {
    let isPlaying: Bool
    /// `false` while only A is placed (awaiting B) — hides the ▶/Save until set.
    let isSet: Bool
    /// `true` while range-editing a saved loop — Save writes back ("Save changes").
    let isEditing: Bool
    let label: String
    let onAudition: () -> Void
    let onSave: () -> Void
    let onClear: () -> Void
    /// Spread over a row of its own, or only as wide as what's on it (`PracticeStatusLine`).
    var fillsTheRow = true

    var body: some View {
        HStack(spacing: 10) {
            if isSet {
                Button(action: onAudition) {
                    Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                        .font(.futura(size: 14, weight: .semibold))
                        .foregroundStyle(PocketColor.active)
                        .frame(width: 38, height: 30)
                        .background(Capsule().fill(PocketColor.active.opacity(0.15)))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isPlaying ? "Pause preview" : "Play preview")
            }

            Text(label)
                .font(.futura(.footnote, weight: .medium))
                .foregroundStyle(PocketColor.textSecondary)
                .lineLimit(1)

            if fillsTheRow { Spacer() }

            if isSet {
                Button(action: onSave) {
                    Text(isEditing ? "Save changes" : "Save as loop")
                        .font(.futura(.footnote, weight: .semibold))
                        .foregroundStyle(PocketColor.confirm)
                        .padding(.horizontal, 12)
                        .frame(height: 30)
                        .background(Capsule().fill(PocketColor.confirm.opacity(0.15)))
                        .overlay(Capsule().strokeBorder(PocketColor.confirm.opacity(0.5), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isEditing ? "Save loop changes" : "Save loop")
            }

            Button(action: onClear) {
                Image(systemName: "xmark")
                    .font(.futura(size: 14, weight: .heavy))
                    .foregroundStyle(PocketColor.danger)
                    .frame(width: 30, height: 30)
                    .background(Circle().fill(PocketColor.danger.opacity(0.15)))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Clear loop")
        }
    }
}

/// The "set the 1" control strip (ADR 0024), shown in place of the mode-instructions
/// line while the downbeat is being placed on the waveform. Two ways to land it: **play
/// along and tap the 1** (the dedicated transport + "Tap the 1" capture here, since the
/// main transport is locked during placement) or **drag the handle** onto a peak. The
/// **✗/✓** pill discards or commits.
struct DownbeatBar: View {
    let isPlaying: Bool
    let onTogglePlay: () -> Void
    let onCapture: () -> Void
    let onConfirm: () -> Void
    let onCancel: () -> Void
    /// The song already has a 1, so ✓ means **correct from here** rather than *set it* — and
    /// the rarer "replace the original" intent needs its own way out (ADR 0154).
    var hasAnchor: Bool = false
    /// How many corrections are already stored; drives the clear affordance.
    var correctionCount: Int = 0
    var onMove: () -> Void = {}
    var onClearCorrections: () -> Void = {}
    /// In the header of a phone on its side, where there's one row for all of it (`PracticeStatusLine`, ADR 0437).
    var onOneRow = false

    var body: some View {
        if onOneRow {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    prompt.minimumScaleFactor(0.85)
                    if correctionCount > 0 { corrections.lineLimit(1).minimumScaleFactor(0.85) }
                }
                Spacer(minLength: 0)
                    .layoutPriority(-1)     // the words have the width first
                Group {
                    if hasAnchor { moveButton }
                    playButton
                    captureButton
                    decision
                }
                .fixedSize()
            }
        } else {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    prompt
                    if hasAnchor {
                        Spacer(minLength: 4)
                        moveButton
                    }
                }
                if correctionCount > 0 { corrections }
                HStack(spacing: 8) {
                    playButton
                    captureButton
                    Spacer()
                    decision
                }
            }
        }
    }

    private var prompt: some View {
        HStack(spacing: 8) {
            Image(systemName: "1.circle")
                .font(.futura(size: 14, weight: .semibold))
                .foregroundStyle(PocketColor.fine)
                // Decorative: the sentence beside it says the whole thing. Unhidden, VoiceOver
                // read the symbol's own name — "one dot circle" — ahead of the instruction.
                .accessibilityHidden(true)
            Text(hasAnchor ? "Mark where the 1 has drifted to"
                           : "Play and tap the 1 — or drag the handle")
                .font(.futura(.footnote, weight: .medium))
                .foregroundStyle(PocketColor.textSecondary)
        }
    }

    /// The rare intent, kept as plain text so it can't be mistaken for the
    /// primary action — most returns to this bar are corrections, not do-overs.
    private var moveButton: some View {
        Button("Move the 1", action: onMove)
            .font(.futura(.caption, weight: .semibold))
            .foregroundStyle(PocketColor.fine)
            .buttonStyle(.plain)
            .accessibilityHint("Replaces the original 1 instead of correcting from here")
    }

    private var corrections: some View {
        HStack(spacing: 6) {
            Text("^[\(correctionCount) correction](inflect: true)")
                .font(.futura(.caption2, weight: .medium))
                .foregroundStyle(PocketColor.textSecondary)
            Button("Clear", action: onClearCorrections)
                .font(.futura(.caption2, weight: .semibold))
                .foregroundStyle(PocketColor.danger)
                .buttonStyle(.plain)
                .accessibilityLabel("Clear all corrections")
        }
    }

    private var playButton: some View {
        iconButton(isPlaying ? "pause.fill" : "play.fill", tint: PocketColor.textPrimary, action: onTogglePlay)
            .accessibilityLabel(isPlaying ? "Pause" : "Play")
    }

    private var captureButton: some View {
        Button(action: onCapture) {
            Label("Tap the 1", systemImage: "hand.tap.fill")
                .font(.futura(.footnote, weight: .semibold))
                .foregroundStyle(PocketColor.fine)
                .padding(.horizontal, 12)
                .frame(height: 30)
                .background(Capsule().fill(PocketColor.fine.opacity(0.18)))
                .overlay(Capsule().strokeBorder(PocketColor.fine.opacity(0.5), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Set the 1 at the playhead")
    }

    private var decision: some View {
        HStack(spacing: 4) {
            iconButton("xmark", tint: PocketColor.danger, action: onCancel)
                .accessibilityLabel("Discard downbeat")
            iconButton("checkmark", tint: PocketColor.confirm, action: onConfirm)
                .accessibilityLabel(hasAnchor ? "Correct the 1 from here" : "Save downbeat")
        }
        .padding(3)
        .background(
            Capsule()
                .fill(PocketColor.background.opacity(0.9))
                .overlay(Capsule().strokeBorder(PocketColor.surfaceBorder, lineWidth: 1))
        )
    }

    private func iconButton(_ systemName: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.futura(size: 14, weight: .heavy))
                .foregroundStyle(tint)
                .frame(width: 30, height: 30)
                .background(Circle().fill(tint.opacity(0.15)))
        }
        .buttonStyle(.plain)
    }
}

/// A text field with a trailing clear (✕) button that appears once it has text.
struct ClearableTextField: View {
    let placeholder: String
    /// What VoiceOver calls the field where the placeholder isn't a name for it, as when it shows a suggested
    /// name (New puzzles, ADR 0380 D2). The placeholder otherwise.
    var label: String?
    /// A UI test's handle on the text field itself, not the row around it.
    var identifier: String?
    @Binding var text: String

    init(_ placeholder: String, label: String? = nil, identifier: String? = nil, text: Binding<String>) {
        self.placeholder = placeholder
        self.label = label
        self.identifier = identifier
        self._text = text
    }

    var body: some View {
        HStack(spacing: 6) {
            if let identifier {
                field.accessibilityIdentifier(identifier)
            } else {
                field
            }
            if !text.isEmpty {
                Button { text = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(PocketColor.textSecondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear text")
            }
        }
    }

    private var field: some View {
        TextField(placeholder, text: $text)
            // A placeholder is not a label. SwiftUI reads it as the field's **value** while the
            // field is empty and drops it the moment anything is typed, so a named loop
            // announced only "Verse riff" with nothing saying what that text was for. The
            // visible `Name` beside it is a separate `Text` in the Form row and never attached
            // to the field. Labelling here covers every `ClearableTextField` at once — loop
            // names, marker names — which is why the fix belongs in the component and not at
            // each call site (ADR 0213 D1).
            .accessibilityLabel(label ?? placeholder)
    }
}
