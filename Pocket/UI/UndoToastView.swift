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
    /// Take it down, keeping what was done. VoiceOver's alone, since with VoiceOver on it stays up (ADR 0424 D3).
    let onClose: () -> Void
    let onUndo: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(message)
                    .font(.futura(.footnote))
                    .foregroundStyle(PocketColor.textPrimary)
                    .lineLimit(1)
                if let detail {
                    Text(detail)
                        .font(.futura(.caption))
                        .foregroundStyle(PocketColor.textSecondary)
                        .lineLimit(2)
                }
            }
            Spacer(minLength: 8)
            Button(action: onUndo) {
                Text("Undo")
                    .font(.futura(.footnote, weight: .semibold))
                    .foregroundStyle(PocketColor.activeText)
            }
            .buttonStyle(.plain)
            .accessibilityHint(hint)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            Capsule()
                .fill(PocketColor.background.opacity(0.92))
                .overlay(Capsule().strokeBorder(PocketColor.surfaceBorder, lineWidth: 1))
                .shadow(color: .black.opacity(0.35), radius: 8, y: 2)
        )
        .background(UndoMessagePlace(clock: clock))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Self.label(message, detail: detail))
        .accessibilityAction(named: "Close message", onClose)
        .accessibilityAction(.escape, onClose)      // the two-finger scrub
    }
}
