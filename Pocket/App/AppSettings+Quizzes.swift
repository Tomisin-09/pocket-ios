import Foundation

/// What the Quizzes list remembers (ADR 0378 D3): the ticked quizzes, each quiz's setting and the round's
/// length. The keys are in `AppSettings.Key`; how each value is read back is `QuizChoices`, which forgives
/// a value a later build wrote.
extension AppSettings {

    /// What an unset key reads as. Named for the reason `jumpBackInPreferenceDefault` is: an `@AppStorage`
    /// default is what SwiftUI uses for an unset key, so every site that binds one of these binds to these.
    static let quizTicksDefault = QuizChoices.startingTicksStored
    static let quizSettingsDefault = ""
    static let quizLengthDefault = QuizRound.startingLength

    /// Clear the list's choices, beside `resetJumpBackInPreference` and for its reason: called once at launch
    /// under `-uiTesting` and nowhere else, so a test that ticks a quiz or changes a setting doesn't leave it
    /// so for the next test, the next run, or the figures the manual is shot through.
    static func resetQuizChoices(store: UserDefaults = .standard) {
        store.removeObject(forKey: Key.quizTicks)
        store.removeObject(forKey: Key.quizSettings)
        store.removeObject(forKey: Key.quizLength)
    }
}
