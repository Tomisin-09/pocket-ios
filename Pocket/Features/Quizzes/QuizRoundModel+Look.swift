import UIKit

/// **Quick look** in a round (ADR 0439). `QuizLooking` has the stages: this starts a look, waits it out, and holds the timed
/// round's clock until the first. With VoiceOver on nothing is taken away: the notes stay, and are read out.
extension QuizRoundModel {
    /// What a question's neck shows.
    enum NeckShows: Equatable {
        case notes, covered, nothing
    }

    /// Whether the question showing is still to have its first look, so there's nothing to answer yet.
    var waitsForALook: Bool { !isAnswered && looking?.stage == .ready }

    var neckShows: NeckShows {
        guard !isAnswered, let looking else { return .notes }
        switch looking.stage {
        case .looking: return .notes
        case .covered: return .covered
        case .ready, .hidden: return .nothing
        }
    }

    /// Right after more than one look, so it comes back (D2).
    var lookedAgain: Bool { progress.currentAnswer == .lookedAgain }

    /// *Show it*, and *Look again*. A timed round's clock, and a slow answer's, start at the first.
    func showIt(at date: Date = .now) {
        guard takesTaps, !isAnswered, looking?.canLook == true else { return }
        looking?.start()
        progress.looks(at: date)
        clock?.start(at: date)
        hasShown()
    }

    /// The notes are on the screen. The look is timed from here and not from the tap, so a slow phone doesn't shorten it.
    func lookHasShown() {
        guard let look = looking?.look, looking?.stage == .looking else { return }
        lookTask?.cancel()
        lookTask = Task { [weak self] in
            do {
                try await Task.sleep(for: look.duration, tolerance: .zero, clock: .continuous)
                self?.looking?.cover()
                try await Task.sleep(for: QuizLook.cover, tolerance: .zero, clock: .continuous)
                self?.looking?.hide()
            } catch {}
        }
    }

    /// The question's look, as it comes up: none where the widget has just shown it.
    func startLooking() {
        endLook()
        let wasSeen = firstWasSeen && progress.index == 0
        looking = wasSeen ? nil : question.flatMap(settings.look(for:)).map(QuizLooking.init)
    }

    /// No look is being waited out any more: it's answered, or something else shows.
    func endLook() {
        lookTask?.cancel()
        lookTask = nil
    }

    func interruptLook() {
        endLook()
        looking?.interrupt()
    }

    /// VoiceOver is on, or has just come on: the notes stay from here, and the round's time is one with Quick look off.
    func stopLooking(at date: Date = .now) {
        endLook()
        looking = nil
        settings.looks = QuizLooks()
        timed = timed?.withoutLooks
        comesBack(at: date)
    }
}

extension QuizTimedRound {
    /// The round as it's played now: with VoiceOver on, one with Quick look off.
    @MainActor var asPlayedNow: QuizTimedRound { UIAccessibility.isVoiceOverRunning ? withoutLooks : self }
}
