import SwiftUI

/// A place in a song or a take as VoiceOver says it, and how far a swipe moves it (ADR 0440 D8). It was a percentage, and a swipe
/// moved it by a twentieth: twelve seconds in a song of four minutes.
enum SpokenTime {
    /// How far a swipe up or down goes along a song or a take.
    static let step: TimeInterval = 5
    /// How far it moves an edge of a take that's being trimmed.
    static let trimStep: TimeInterval = 0.5

    /// *1 minute, 5 seconds*, as iOS's own formatter has it. Written by hand, since a strip asks for it on every frame a song
    /// plays and that one takes sixty times as long.
    static func said(_ seconds: TimeInterval) -> String {
        let whole = Int(max(0, seconds).rounded()), minutes = whole / 60, rest = whole % 60
        let left = rest == 1 ? "1 second" : "\(rest) seconds"
        guard minutes > 0 else { return left }
        return (minutes == 1 ? "1 minute" : "\(minutes) minutes") + (rest == 0 ? "" : ", " + left)
    }

    /// *12.5 seconds*, for an edge that moves by halves.
    static func saidToTheHalf(_ seconds: TimeInterval) -> String {
        Duration.seconds((max(0, seconds) * 2).rounded() / 2)
            .formatted(.units(allowed: [.minutes, .seconds], width: .wide, fractionalPart: .init(lengthLimits: 0...1)))
    }

    /// Where a swipe goes from `seconds`, and never outside the recording.
    static func stepped(_ seconds: TimeInterval, _ direction: AccessibilityAdjustmentDirection,
                        by step: TimeInterval = step, in duration: TimeInterval) -> TimeInterval {
        min(max(direction == .increment ? seconds + step : seconds - step, 0), duration)
    }
}

extension View {
    /// A strip that's one thing to VoiceOver: a place in a recording, which a swipe up or down moves along it.
    /// - Parameter move: takes the new place as `0…1`.
    func isAPlace(named name: String, at fraction: Double, of duration: TimeInterval, and more: String? = nil,
                  move: @escaping (Double) -> Void) -> some View {
        let seconds = fraction * duration
        return accessibilityElement()
            .accessibilityLabel(name)
            .accessibilityValue("\(SpokenTime.said(seconds)) of \(SpokenTime.said(duration))"
                                + (more.map { ". " + $0 } ?? ""))
            .accessibilityAddTraits(.updatesFrequently)
            .accessibilityAdjustableAction { direction in
                guard duration > 0 else { return }
                move(SpokenTime.stepped(seconds, direction, in: duration) / duration)
            }
    }
}
