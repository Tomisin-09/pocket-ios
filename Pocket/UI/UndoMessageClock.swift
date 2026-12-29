import SwiftUI

/// **How long an Undo message stays up** (ADR 0424), for each place that shows one: the song player, the lists and the
/// song map.
///
/// Its time is a few seconds. With VoiceOver on that has gone before the message can be found, and nothing says it came up.
/// So it's read out, and it stays until it's used, closed or followed by another.
///
/// **Or until something opens over it.** A delete waits for its message to go (ADR 0125), and what Undo puts back is from when
/// the message came up. Left there under another screen, a song just deleted could be found again by whatever that screen
/// adds, or a loop put back over newer work.
@MainActor
final class UndoMessageClock {

    /// What it asks, and what it does, of VoiceOver. A test puts its own in.
    var isVoiceOverOn: @MainActor () -> Bool = { UIAccessibility.isVoiceOverRunning }
    var readOut: @MainActor (String) -> Void = UndoMessageClock.announce
    /// Where the message is drawn. `nil` with nothing drawn, as in a test of a list's own bookkeeping.
    weak var view: UIView?

    /// Before it's read out: time for the menu or the sheet it came from to go. VoiceOver speaks as one closes, and an
    /// announcement made just then can be lost.
    private static let breath: Duration = .milliseconds(700)

    /// Returns `true` once the message's time is up, or `false` if it was taken down first.
    func timeIsUp(for message: String, detail: String? = nil, after window: Duration) async -> Bool {
        do {
            if isVoiceOverOn() {
                try await Task.sleep(for: Self.breath)
                readOut(Self.spoken(message, detail: detail, saysWhere: !isCovered))
            }
            try await Task.sleep(for: window)
            while isVoiceOverOn(), !isCovered { try await Task.sleep(for: .seconds(1)) }
            return true
        } catch {
            return false
        }
    }

    /// The message as VoiceOver reads it: its second line with it, the dot in that as a pause.
    static func words(_ message: String, detail: String?) -> String {
        [message, detail?.replacingOccurrences(of: " · ", with: ", ")].compactMap { $0 }.joined(separator: ". ")
    }

    /// What's read out as it comes up: its words, then where to find Undo, unless something is over it.
    static func spoken(_ message: String, detail: String?, saysWhere: Bool) -> String {
        words(message, detail: detail) + "." + (saysWhere ? " Undo is at the bottom of the screen." : "")
    }

    /// Whether a screen, an alert or a menu is open over the message. One on its way out doesn't count.
    private var isCovered: Bool {
        var responder: UIResponder? = view
        while let next = responder, !(next is UIViewController) { responder = next.next }
        guard let over = (responder as? UIViewController)?.presentedViewController else { return false }
        return !over.isBeingDismissed
    }

    /// Said over whatever VoiceOver is saying, and not cut short by what it says next.
    private static func announce(_ words: String) {
        var text = AttributedString(words)
        text.accessibilitySpeechAnnouncementPriority = .high
        AccessibilityNotification.Announcement(text).post()
    }
}

/// Tells a clock where its message is drawn, so it can see what opens over it.
struct UndoMessagePlace: UIViewRepresentable {
    let clock: UndoMessageClock

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.isUserInteractionEnabled = false
        return view
    }

    func updateUIView(_ view: UIView, context: Context) { clock.view = view }
}
