/// The puzzles' guides (ADR 0418).
extension UITestHooks {
    /// The ⓘ in a puzzle's settings, and the one on an answer.
    static let quizGuideInSettings = "quizzes.guide"
    static let quizGuideOnAnswer = "quiz.guide"
    /// *Done*, on a guide over a round.
    static let quizGuideDone = "quiz.guide.done"
    /// Under a guide's neck: what it shows.
    static let quizGuideCaption = "quiz.guide.caption"
    /// The last card, *Why it works*.
    static let quizGuideWhy = "quiz.guide.why"
    /// Something to tap in a guide, by its puzzle's own name for it: an interval's frets, a kind, a scale, a number.
    static func quizGuideChoice(_ name: String) -> String { "quiz.guide.choice.\(name)" }
}
