import Foundation

/// A round's progressions: Fill the gaps' chips and *Check*, and a chord tapped to hear (ADR 0378 D2).
extension QuizRoundModel {
    /// A gap tapped: the next chip goes there.
    func select(gap place: Int) {
        guard takesAnswers, case .fillTheGaps(let asked) = question, asked.hidden.contains(place) else { return }
        activeGap = place
    }

    /// A chip tapped: it fills the gap that's waiting, plays there, and the next empty gap waits.
    func fill(with chip: Numeral) {
        guard takesAnswers, case .fillTheGaps(let asked) = question, let first = asked.hidden.first else { return }
        let place = activeGap.flatMap { asked.hidden.contains($0) ? $0 : nil } ?? first
        fills[place] = chip
        play(QuizSound.progression([chip.step], in: asked.key))
        let hidden = asked.hidden
        let start = hidden.firstIndex(of: place) ?? 0
        activeGap = (1...hidden.count).map { hidden[(start + $0) % hidden.count] }
            .first { fills[$0] == nil } ?? place
    }

    /// Whether every gap holds a chip, so *Check* can answer.
    var canCheck: Bool {
        guard !isAnswered, case .fillTheGaps(let asked) = question else { return false }
        return !asked.hidden.isEmpty && asked.hidden.allSatisfy { fills[$0] != nil }
    }

    func check() {
        guard canCheck, takesTaps, case .fillTheGaps(let asked) = question else { return }
        settle(asked.isRight(fills), nextIsClear: false)
    }

    /// A progression's chord tapped, played on its own.
    func strum(place: Int) {
        guard takesTaps, let question else { return }
        switch question {
        case .fillTheGaps(let asked) where asked.steps.indices.contains(place):
            play(QuizSound.progression([asked.steps[place]], in: asked.key))
        case .whichProgression(let asked) where asked.steps.indices.contains(place):
            play(QuizSound.progression([asked.steps[place]], in: asked.key))
        case .stayInPosition(let asked) where asked.steps.indices.contains(place):
            show(chord: place, of: asked)
        default:
            break
        }
    }
}
