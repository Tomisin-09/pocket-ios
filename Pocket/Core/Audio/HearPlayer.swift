import Foundation
import Observation

/// What a **Hear** button plays through (ADR 0381): the recorded guitar, as the puzzles play it
/// (`QuizGuitar`), a phrase at a time. Its guitar opens on the first tap, never as the screen appears, so a
/// screen that's only looked at never takes the sound from the player's music; it keeps the notes (about
/// 35 MB) until the screen lets the player go, so the next tap plays at once.
///
/// **It never plays on unseen** (D4): no claim on the lock screen (ADR 0303 D1, amended). A phrase stops, and
/// isn't picked up again, when its button stops it, when its screen goes or the app goes to the background
/// (`closesWhenUnseen`), and when Red Moon's sound is cut from outside: a call, Siri, the headphones taken
/// out (ADR 0323).
@MainActor
@Observable
final class HearPlayer {

    /// From a tap until the phrase is over or stopped: what a button reads as Stop.
    private(set) var isPlaying = false
    /// When the phrase playing starts to be heard, on the clock a board's walk reads: `nil` until it's
    /// placed, and once it's over. A board that walks with the sound starts its walk here
    /// (`docs/audio-gotchas.md`: a screen shows what is heard), not as the tap lands: the first tap loads
    /// the notes first.
    private(set) var startedAt: Date?

    @ObservationIgnored private var guitar: QuizGuitar?
    @ObservationIgnored private var playing: Task<Void, Never>?
    @ObservationIgnored private var interruptions: AudioInterruptionObserver?

    /// Play `phrase`, `seconds` long, stopping whatever was playing first. The first time, the notes load and
    /// the engine starts before it plays.
    func play(_ phrase: GuitarPhrase, lasting seconds: Double) {
        stop()
        let guitar = self.guitar ?? QuizGuitar()
        self.guitar = guitar
        if interruptions == nil {
            interruptions = AudioInterruptionObserver(onCut: { [weak self] in self?.close() })
        }
        isPlaying = true
        playing = Task { [weak self] in
            await guitar.open()
            // Another tap may have begun opening it before this one: wait for that to finish.
            while guitar.state == .opening, !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(10))
            }
            guard !Task.isCancelled else { return }
            let heard = guitar.state == .ready ? await guitar.heard(guitar.play(phrase)) : nil
            guard !Task.isCancelled else { return }
            guard let heard else {
                self?.finish()
                return
            }
            self?.startedAt = Date.now.addingTimeInterval(Self.seconds(heard.startsAt - .now))
            try? await Task.sleep(until: heard.startsAt + .seconds(seconds), clock: .continuous)
            guard !Task.isCancelled else { return }
            self?.finish()
        }
    }

    /// Stop what plays, as the hand lands on the strings.
    func stop() {
        playing?.cancel()
        playing = nil
        guitar?.stop()
        finish()
    }

    /// Stop, and once the stop has played out, stop the engine and give the sound back to the rest of the
    /// phone. The notes stay loaded.
    func close() {
        stop()
        guitar?.close()
    }

    private func finish() {
        isPlaying = false
        startedAt = nil
    }

    private static func seconds(_ duration: Duration) -> Double {
        Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
    }
}
