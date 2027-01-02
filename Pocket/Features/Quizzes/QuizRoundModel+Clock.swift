import Foundation
import SwiftData

/// A timed round's clock (ADR 0435). It has one while it's timed, and `QuizClock` has the rules: this says when.
extension QuizRoundModel {
    /// The round starts. *Try these 4* isn't timed, since it's a different round every time. Nor is another round once the plan
    /// has ended and taken a mix's other puzzles: what's left would pass for the mix.
    func startClock(at date: Date) {
        let isWhole = timed?.quizzes == Set(progress.items.map(\.question.quiz))
        clock = isWhole && !isRetry ? QuizClock(startedAt: waitsForALook ? nil : date) : nil
        time = nil
    }

    /// Answered, so it stops until the next question shows.
    func stopClock(at date: Date, right: Bool) {
        clock?.stop(at: date)
        if !right { clock?.miss() }
    }

    /// Red Moon isn't in front any more: a call, another app, the phone locked.
    func goesAway(at date: Date = .now) {
        clock?.stop(at: date)
        interruptLook()
    }

    /// And is again. An answer being read has stopped it already, and a question waiting for its look hasn't started it.
    func comesBack(at date: Date = .now) {
        if !isAnswered, !progress.isOver, !waitsForALook { clock?.start(at: date) }
    }

    /// The end: its time kept where it's the quickest, and said either way. The missed questions' save carries it.
    func keepTime(at date: Date, in context: ModelContext) {
        guard let timed, let clock else { return }
        let seconds = clock.seconds(at: date)
        time = QuizRoundTime(seconds: seconds, misses: clock.misses,
                             before: QuizTimeKeeper.keep(seconds, for: timed, at: date, in: context))
    }
}
