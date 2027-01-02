import SwiftUI

/// **How long an Undo message stays up** (ADR 0424), for each place that shows one: the song player, the lists and the
/// song map.
///
/// Ten seconds (ADR 0440 D9): four was too few for anyone who reads, aims or speaks slowly, and the app can't tell that Voice
/// Control or a keyboard is in use. With VoiceOver on even that has gone before the message can be found, and nothing says it
/// came up. So it's read out, and it stays until it's used, closed or followed by another. With Switch Control on it stays too.
///
/// **Or until something opens over it**, once it has had its first four seconds. A delete waits for its message to go (ADR 0125),
/// and what Undo puts back is from when the message came up. Left there under another screen, a song just deleted could be found
/// again by whatever that screen adds, or a loop put back over newer work.
@MainActor
final class UndoMessageClock {

    /// How long it's up whatever happens, as it always was.
    static let first: Duration = .seconds(4)
    /// And how much longer, unless something opens over it. A test puts its own in.
    var longer: Duration = .seconds(6)

    /// What it asks, and what it does, of VoiceOver. A test puts its own in.
    var isVoiceOverOn: @MainActor () -> Bool = { UIAccessibility.isVoiceOverRunning }
    var isSwitchControlOn: @MainActor () -> Bool = { UIAccessibility.isSwitchControlRunning }
    var readOut: @MainActor (String) -> Void = { AccessibilityNotification.say($0) }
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
            let end = ContinuousClock.now + longer
            while !isCovered, isVoiceOverOn() || isSwitchControlOn() || ContinuousClock.now < end {
                try await Task.sleep(for: .milliseconds(500))
            }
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
        var controller = responder as? UIViewController
        while let here = controller {
            var over = here.presentedViewController
            // iOS presents the search of a list that's being searched, and the message is still in front of that.
            while let search = over as? UISearchController { over = search.presentedViewController }
            if let over, !over.isBeingDismissed { return true }
            controller = here.parent
        }
        return false
    }
}

extension AccessibilityNotification {
    /// Said by VoiceOver over whatever it's saying, and not cut short by what it says next. Nothing without it.
    static func say(_ words: String) {
        var text = AttributedString(words)
        text.accessibilitySpeechAnnouncementPriority = .high
        Announcement(text).post()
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
