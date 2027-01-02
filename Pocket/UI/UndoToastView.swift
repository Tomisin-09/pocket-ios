import SwiftUI

/// Transient "Deleted X · Undo" toast after a destructive action (ADR 0019). A floating pill:
/// the message, then an Undo action. Taking it down is the caller's job (the waveform model's,
/// `RowDeletionCoordinator`'s on the list screens, or the song map's), once `UndoMessageClock` says its
/// time is up; this view just renders and reports the tap.
///
/// Lives in `UI/` rather than the waveform because both destructive surfaces now share it — the
/// waveform's loop/marker deletes (its original home) and every list row's delete via
/// `.pocketRowActions`.
struct UndoToastView: View {
    /// What Undo does after a delete, in VoiceOver's words.
    static let deletedHint = "Restores the deleted item"

    /// The whole message is one button to VoiceOver and Voice Control. Combined, it was named for what had been done, with no
    /// *Undo* in it for anyone told to look for one (ADR 0424 D2).
    static func label(_ message: String, detail: String?) -> String {
        "Undo. " + UndoMessageClock.words(message, detail: detail)
    }

    let message: String
    /// A second line, for a delete that keeps something (ADR 0264 D2): *"Its 2 references stay in
    /// References"*. The toast grows to two lines for it and stays one line without.
    var detail: String?
    /// What Undo does here, for VoiceOver. No default, so every caller says its own: while a delete's words
    /// were the default, the song player said them after a change that had deleted nothing.
    let hint: String
    /// What says when its time is up, and has to know where it's drawn.
    let clock: UndoMessageClock
    /// Take it down, keeping what was done: a swipe down, or VoiceOver's action, since with VoiceOver on it stays up (ADR 0424 D3).
    let onClose: () -> Void
    let onUndo: () -> Void
    @Environment(\.dynamicTypeSize) private var textSize

    /// A pill, and a card once its words take several lines.
    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: textSize.isAccessibilitySize ? 24 : 999) }

    var body: some View {
        Group {
            if textSize.isAccessibilitySize {
                // Beside *Undo* a word of the message had half the screen, and the rest was *…*.
                VStack(alignment: .leading, spacing: 10) {
                    words.frame(maxWidth: .infinity, alignment: .leading)
                    undo
                }
            } else {
                HStack(spacing: 12) {
                    words
                    Spacer(minLength: 8)
                    undo
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            shape
                .fill(PocketColor.background.opacity(0.92))
                .overlay(shape.strokeBorder(PocketColor.surfaceBorder, lineWidth: 1))
                .shadow(color: .black.opacity(0.35), radius: 8, y: 2)
        )
        .background(UndoMessagePlace(clock: clock))
        // Ten seconds is a while to have something over the foot of the screen, so it can be sent (ADR 0440 D9).
        .contentShape(shape)
        .gesture(DragGesture(minimumDistance: 12).onEnded { if $0.translation.height > 12 { onClose() } })
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Self.label(message, detail: detail))
        .accessibilityAction(named: "Close message", onClose)
        .accessibilityAction(.escape, onClose)      // the two-finger scrub
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 2) {
            RowTitle(message, symbol: nil)
                .font(.futura(.footnote))
                .foregroundStyle(PocketColor.textPrimary)
                .lineLimitUntilLarge(1)
            if let detail {
                Text(detail)
                    .font(.futura(.caption))
                    .foregroundStyle(PocketColor.textSecondary)
                    .lineLimitUntilLarge(2)
            }
        }
    }

    private var undo: some View {
        Button(action: onUndo) {
            Text("Undo")
                .font(.futura(.footnote, weight: .semibold))
                .foregroundStyle(PocketColor.activeText)
                .wordsToTap()
        }
        .buttonStyle(.plain)
        .accessibilityHint(hint)
    }
}
