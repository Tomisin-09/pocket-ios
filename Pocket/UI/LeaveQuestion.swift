import UIKit

/// What leaving somewhere asks: its title, what would be lost, and the button that stays. The one that goes
/// says *Leave* everywhere.
struct LeaveQuestion: Equatable {
    let title: String
    let losing: String
    let stay: String

    /// Work a screen keeps only on *Done* or *Save* (ADR 0343).
    static func unsaved(_ losing: String) -> LeaveQuestion {
        LeaveQuestion(title: LeaveWarning.title, losing: losing, stay: LeaveWarning.stay)
    }

    /// A routine being played (ADR 0272).
    static let routine = LeaveQuestion(title: "Leave this routine?",
                                       losing: "Blocks you've finished stay in your practice log.",
                                       stay: "Keep practising")

    /// One question for everything that would go, newest last. It says what each would lose, the newest first,
    /// and a routine being played is always the title: a note open over one would otherwise be all it named.
    static func about(_ held: [LeaveQuestion]) -> LeaveQuestion? {
        guard let newest = held.last else { return nil }
        let main = held.contains(routine) ? routine : newest
        var losing: [String] = []
        for each in held.reversed() where !losing.contains(each.losing) { losing.append(each.losing) }
        return LeaveQuestion(title: main.title, losing: losing.joined(separator: " "), stay: main.stay)
    }
}

/// A `LeaveQuestion` for a way out that isn't a button on the screen: a tapped reminder (ADR 0387).
///
/// UIKit's alert, from whatever is on top, because the work can be under a sheet or be a cover itself. A SwiftUI
/// alert belongs to one view, and that view can't present it over a sheet of its own.
@MainActor
enum LeaveAlert {
    private weak static var current: UIAlertController?

    static func ask(_ question: LeaveQuestion, leave: @escaping @MainActor () -> Void) {
        let alert = UIAlertController(title: question.title, message: question.losing, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: question.stay, style: .cancel))
        alert.addAction(UIAlertAction(title: LeaveWarning.leave, style: .destructive) { _ in leave() })
        // A second reminder while the first one's question is still up. The newest is the one just tapped.
        if let current, current.presentingViewController != nil {
            current.dismiss(animated: false) { present(alert) }
        } else {
            present(alert)
        }
    }

    private static func present(_ alert: UIAlertController) {
        guard let top = UIApplication.shared.topViewController else { return }
        current = alert
        top.present(alert, animated: true)
    }
}
