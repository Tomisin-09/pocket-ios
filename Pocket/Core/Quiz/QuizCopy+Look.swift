import Foundation

/// Quick look's words (ADR 0439): its setting in a puzzle's sheet, its two buttons, and what another look does.
extension QuizCopy {
    static let quickLook = "Quick look"
    static let showIt = "Show it"
    static let lookAgain = "Look again"

    /// The segment, and what VoiceOver says for it.
    static func segment(_ look: QuizLook?) -> (text: String, spoken: String) {
        switch look {
        case nil: ("Off", "Off")
        case .twoSeconds: ("2 s", "2 seconds")
        case .oneSecond: ("1 s", "1 second")
        case .halfSecond: ("½ s", "Half a second")
        }
    }

    /// Under it: what it does, and which of the puzzle's questions it's for where that isn't all of them.
    static func lookLine(_ quiz: Quiz, in settings: QuizSettings) -> String {
        if quiz == .triads, settings.triadsAsk == .find { return "Finding a triad has no shape to show." }
        let several = quiz == .twoNotes
        let shown = several ? "The notes" : (quiz == .nameTheNote ? "The note" : "The shape")
        guard let look = settings.looks[quiz] else {
            return "\(shown) \(several ? "stay" : "stays") up while you answer."
        }
        let line = "\(shown) \(several ? "show" : "shows") for \(lookWords(look)), then you answer from memory."
        if several { return line + " Only when it asks which interval." }
        return quiz == .triads && settings.triadsAsk == .both ? line + " Only when you're naming it." : line
    }

    private static func lookWords(_ look: QuizLook) -> String {
        switch look {
        case .twoSeconds: "2 seconds"
        case .oneSecond: "a second"
        case .halfSecond: "half a second"
        }
    }

    /// Under that, with VoiceOver on.
    static let lookWithVoiceOver = "With VoiceOver on, the notes stay up and are read out."

    /// At the end of a puzzle's row: "1-second look", which a line can't end inside the hyphen of. `nil` where it's off, or has nothing to show.
    static func lookValue(_ quiz: Quiz, in settings: QuizSettings) -> String? {
        if quiz == .triads, settings.triadsAsk == .find { return nil }
        return switch settings.looks[quiz] {
        case nil: nil
        case .twoSeconds: "2-\u{2060}second look"
        case .oneSecond: "1-\u{2060}second look"
        case .halfSecond: "half-\u{2060}second look"
        }
    }

    /// On a right answer's card, after another look.
    static let lookedAgain = "You looked again, so it comes back in a later round."

    /// At the end, as slow answers have.
    static func lookedAgainComeBack(_ count: Int) -> String {
        count == 1 ? "One you looked at again comes back too." : "\(count) you looked at again come back too."
    }
}
