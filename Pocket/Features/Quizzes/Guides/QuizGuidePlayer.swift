import Foundation
import Observation

/// What a guide plays, and what of it lights as it's heard (ADR 0418 D3). Opened from an answer it plays through the
/// round's guitar. Opened from a puzzle's settings it has one of its own, which opens with the first thing tapped, so a
/// guide that's only read never takes the sound from the player's music.
@MainActor
@Observable
final class QuizGuidePlayer {
    /// Which of the steps last played is sounding: a scale's note, a shape's, a progression's chord. `nil` once they're
    /// over, and for anything that has none.
    private(set) var lit: Int?

    @ObservationIgnored private let guitar: QuizGuitar
    @ObservationIgnored private let isBorrowed: Bool
    @ObservationIgnored private var lighting: Task<Void, Never>?

    init(borrowing guitar: QuizGuitar? = nil) {
        self.guitar = guitar ?? QuizGuitar(atRest: true)
        isBorrowed = guitar != nil
    }

    /// Play `phrase`, stopping whatever was playing. Each of `steps` is so many seconds into it, and lights from when
    /// it's heard until the next, the last for `last` seconds.
    func play(_ phrase: GuitarPhrase, steps: [Double] = [], last: Double = 0) {
        lighting?.cancel()
        lit = nil
        let play = guitar.play(phrase)
        guard let end = steps.last.map({ $0 + last }) else { return }
        lighting = Task { [weak self] in
            guard let heard = await self?.guitar.heard(play) else { return }
            for (step, seconds) in (steps + [end]).enumerated() {
                try? await Task.sleep(until: heard.startsAt + .seconds(seconds), clock: .continuous)
                // A call or a locked phone stops the guitar and nothing here, so this asks.
                guard let self, !Task.isCancelled else { return }
                lit = step < steps.count && guitar.state == .ready ? step : nil
            }
        }
    }

    /// Stop what's playing, and stay ready for what's tapped next.
    func hush() {
        lighting?.cancel()
        lit = nil
        guitar.stop()
    }

    /// The guide has gone, or Red Moon has left the screen (ADR 0378 D6). Its own guitar gives the sound back until
    /// something else is tapped. A round's only stops: the round closes it, and rests it, itself.
    func rest() {
        hush()
        if !isBorrowed { guitar.rest() }
    }
}
