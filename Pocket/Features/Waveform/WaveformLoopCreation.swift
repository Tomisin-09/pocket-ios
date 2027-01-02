import SwiftUI

// Loop creation control strips (design brief §4.1 #9): the A/B span strip (ADR 0041)
// and the downbeat-placement strip (ADR 0024), each shown in place of the
// mode-instructions line for their respective flow.

/// The **A/B span** strip (ADR 0041), shown in place of the mode-instructions line
/// while a span is in play. Unlike `EditToolbar` there's no ✗/✓ gate and the
/// transport stays live: while forming it just prompts for B; once A↔B is set it
/// carries ▶ audition · the span times · **Save as loop** · **✕** clear. Saving
/// promotes the ephemeral span to a real loop; ✕ drops it and plays on through.
/// While a saved loop's ends are moved, its name is over the times, and is the one thing here that can be cut (ADR 0438).
struct ABSpanBar: View {
    let isPlaying: Bool
    /// `false` while only A is placed (awaiting B) — hides the ▶/Save until set.
    let isSet: Bool
    /// `true` while range-editing a saved loop — Save writes back ("Save changes").
    let isEditing: Bool
    /// The saved loop whose ends these are, and `nil` with a new span.
    var name: String?
    /// The span's times, or what to tap next.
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
                        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)   // its button doesn't grow
                        .foregroundStyle(PocketColor.activeText)
                        .frame(width: 38, height: 30)
                        .background(Capsule().fill(PocketColor.active.opacity(0.15)))
                }
                .buttonStyle(.plain)
                .symbolButton(isPlaying ? "Pause preview" : "Play preview", isPlaying ? "pause.fill" : "play.fill")
            }

            words
                .frame(maxWidth: fillsTheRow ? .infinity : nil, alignment: .leading)

            if isSet {
                Button(action: onSave) {
                    Text(isEditing ? "Save changes" : "Save as loop")
                        .font(.futura(.footnote, weight: .semibold))
                        .foregroundStyle(PocketColor.confirmText)
                        .padding(.horizontal, 12)
                        .asTallAsItsWords()
                        .background(Capsule().fill(PocketColor.confirm.opacity(0.15)))
                        .overlay(Capsule().strokeBorder(PocketColor.confirmText.opacity(0.5), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .fixedSize()
                .accessibilityLabel(isEditing ? "Save loop changes" : "Save loop")
            }

            Button(action: onClear) {
                Image(systemName: "xmark")
                    .font(.futura(size: 14, weight: .heavy))
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .foregroundStyle(PocketColor.dangerText)
                    .frame(width: 30, height: 30)
                    .background(Circle().fill(PocketColor.danger.opacity(0.15)))
                    .roomToTouch()
            }
            .buttonStyle(.plain)
            .symbolButton("Clear loop", "xmark")
        }
    }

    /// Two small lines are as tall as the chips this takes the place of, so the waveform stays where it is.
    @ViewBuilder private var words: some View {
        if let name {
            VStack(alignment: .leading, spacing: 0) {
                Text(name)
                    .foregroundStyle(PocketColor.textPrimary)
                    .lineLimit(1)
                times
            }
            .font(.futura(.caption, weight: .medium))
            .accessibilityElement(children: .combine)
        } else {
            times.font(.futura(.footnote, weight: .medium))
        }
    }

    private var times: some View {
        Text(label)
            .foregroundStyle(PocketColor.textSecondary)
            // An hour's recording is *1:10:00 – 1:20:00*, and a zoomed display has room for half of that.
            .lineLimit(name == nil && fillsTheRow ? 2 : 1)
            .minimumScaleFactor(0.7)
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
        Button(action: onMove) {
            Text("Move the 1")
                .font(.futura(.caption, weight: .semibold))
                .foregroundStyle(PocketColor.fine)
                .wordsToTap(height: 28)     // ✗ and ✓ are just under it
        }
        .buttonStyle(.plain)
        .accessibilityHint("Replaces the original 1 instead of correcting from here")
    }

    private var corrections: some View {
        HStack(spacing: 6) {
            Text("^[\(correctionCount) correction](inflect: true)")
                .font(.futura(.caption2, weight: .medium))
                .foregroundStyle(PocketColor.textSecondary)
            Button(action: onClearCorrections) {
                Text("Clear")
                    .font(.futura(.caption2, weight: .semibold))
                    .foregroundStyle(PocketColor.dangerText)
                    .wordsToTap(height: 28)     // *Tap the 1* is just under it
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Clear all corrections")
        }
    }

    private var playButton: some View {
        iconButton(isPlaying ? "pause.fill" : "play.fill", isPlaying ? "Pause" : "Play",
                   tint: PocketColor.textPrimary, action: onTogglePlay)
    }

    private var captureButton: some View {
        Button(action: onCapture) {
            Label("Tap the 1", systemImage: "hand.tap.fill")
                .font(.futura(.footnote, weight: .semibold))
                .foregroundStyle(PocketColor.fine)
                .padding(.horizontal, 12)
                .asTallAsItsWords()
                .background(Capsule().fill(PocketColor.fine.opacity(0.18)))
                .overlay(Capsule().strokeBorder(PocketColor.fine.opacity(0.5), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Set the 1 at the playhead")
        .accessibilityInputLabels(["Tap the 1"])
    }

    private var decision: some View {
        HStack(spacing: 4) {
            iconButton("xmark", "Discard downbeat", tint: PocketColor.dangerText, action: onCancel)
            iconButton("checkmark", hasAnchor ? "Correct the 1 from here" : "Save downbeat",
                       tint: PocketColor.confirmText, action: onConfirm)
        }
        .padding(3)
        .background(
            Capsule()
                .fill(PocketColor.background.opacity(0.9))
                .overlay(Capsule().strokeBorder(PocketColor.surfaceBorder, lineWidth: 1))
        )
    }

    private func iconButton(_ systemName: String, _ name: String, tint: Color,
                            action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.futura(size: 14, weight: .heavy))
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .foregroundStyle(tint)
                .frame(width: 30, height: 30)
                .background(Circle().fill(tint.opacity(0.15)))
                .roomToTouch(width: 34)     // ✕ and ✓ are 4 points apart
        }
        .buttonStyle(.plain)
        .symbolButton(name, systemName)
    }
}

private extension View {
    /// A pill on these two bars: as tall as the buttons beside it, and taller when its words are, at an iPad's largest text.
    func asTallAsItsWords() -> some View {
        padding(.vertical, 2).frame(minHeight: 30)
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
                        .roomToTouch()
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
